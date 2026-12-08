# Fix: Stale E2E Key After Token Refresh

## Problem

After the access token expired and was transparently refreshed via
`POST /auth/refresh`, subsequent REST API calls and WebSocket messages could
**not be decrypted**, failing with:

```
[ChatbotRepositoryImpl] Failed to decrypt first_message_preview for session
<a24f788e-...>: Bad state: E2E string decryption failed:
JoseException: Could not decrypt`/verify payload
```

The same failure affected the WebSocket chat — `chunk` and `done` frames
arrived encrypted with the new e2e key but were decrypted with the old key.

**Key observation:** restarting the app fixed everything, because on restart
the correct (rotated) e2e key was loaded from secure storage. The stored key
was always correct — only the **in-memory captured/cached** key was stale.

## Root Cause

The token refresh flow rotates the e2e key (the backend returns a new
`e2e_key` in the decrypted refresh response, and `TokenRefreshInterceptor`
persists it to secure storage). The bug was a **race condition between key
rotation and key consumption** in two separate code paths.

### REST path (`ChatbotRepositoryImpl`)

The e2e key was captured by the use case **before** the network call and
passed down to the repository as a parameter:

```
UseCase.readE2eKey()  →  Repository.getChatbotSessions(e2eKey: oldKey)
                                    │
                                    ▼  (token expired → 401)
                          TokenRefreshInterceptor
                                    │  rotates e2e key in storage → newKey
                                    ▼  retries request with new access token
                          Backend returns body encrypted with newKey
                                    │
                                    ▼
                          Repository decrypts first_message_preview
                          with oldKey  →  JoseException ❌
```

The retried response's field-level JWE payloads (`first_message_preview`,
session message `data`) were encrypted with the **new** e2e key, but the
repository decrypted them with the **old** `e2eKey` parameter that was
captured before the refresh happened.

Note that `ResponseDecryptionInterceptor` — which decrypts the **top-level**
`encrypted_payload` body — was already correct, because it reads the e2e key
from storage at decryption time. Only the **field-level** decryption in the
repository was stale.

### WebSocket path (`AiAssistantBloc`)

`_e2eKey` was cached at `_connect()` time and only updated when the
`AiAssistantTokenRefreshed` event was processed. A `chunk` frame encrypted
with the new key could arrive **before** that event ran through the BLoC's
event loop, so `_decryptField` used the stale cached key and failed.

## Fix

The guiding principle: **read the e2e key from secure storage at decryption
time**, exactly as `ResponseDecryptionInterceptor` already does. A key
captured before a network call can go stale if a refresh rotates it while
the call is in flight; a key read at decryption time is always current.

### 1. `ChatbotRepositoryImpl` — read e2e key from storage at decryption time

- Injected `AuthTokenStorage` into the repository constructor.
- `getChatbotSessions` and `getChatbotSessionMessages` now read the e2e key
  from storage **after** the network response arrives, immediately before
  decryption.
- Removed the `e2eKey` parameter from both methods.
- Added a `_readE2eKey()` helper that delegates to `_tokenStorage.readE2eKey()`.

This guarantees the key is current even if a refresh rotated it while the
request was queued/retried by `TokenRefreshInterceptor`.

### 2. `ChatbotRepository` (domain contract) — removed `e2eKey` parameter

Updated the abstract method signatures to match the implementation. The
contract now documents *why* the key is read from storage rather than passed
in.

### 3. Use cases — simplified

`GetChatbotSessionsUseCase` and `GetChatbotSessionMessagesUseCase` no longer
read or pass the e2e key. This:
- Removes the stale-capture point entirely.
- Simplifies the use cases (fewer dependencies).
- Keeps the key concern inside the repository, where decryption happens.

`AuthTokenStorage` was removed from both use cases' constructors.

### 4. `AiAssistantBloc` — key-rotation-resilient WebSocket decryption

The cached `_e2eKey` is kept for performance (avoids a storage read on every
chunk), but `_decryptField` now has a **one-shot fallback to storage** on
decryption failure:

1. Try to decrypt with the cached `_e2eKey`.
2. On failure, re-read the key from `AuthTokenStorage`.
3. If the storage key differs from the cached key, retry the decryption
   with it.
4. On success, update `_e2eKey` so subsequent chunks use it directly
   (no repeated fallback).
5. On a second failure, give up and log.

This handles the race where a chunk encrypted with the new key arrives
before the `AiAssistantTokenRefreshed` event updates `_e2eKey`. The
existing `_onTokenRefreshed` handler still proactively refreshes the cached
key, so the fallback is only needed for the brief window between the
backend rotating the key and the BLoC processing the refresh event.

### 5. `service_locator.dart` — DI updates

- `ChatbotRepositoryImpl` now receives `AuthTokenStorage`.
- `GetChatbotSessionsUseCase` and `GetChatbotSessionMessagesUseCase` no
  longer receive `AuthTokenStorage`.

## Files Changed

| File | Change |
|------|--------|
| `lib/domain/repositories/chatbot_repository.dart` | Removed `e2eKey` param from `getChatbotSessions` and `getChatbotSessionMessages`; updated docs. |
| `lib/data/repositories/chatbot_repository_impl.dart` | Inject `AuthTokenStorage`; read e2e key from storage at decryption time; added `_readE2eKey()`. |
| `lib/domain/use_cases/get_chatbot_sessions_use_case.dart` | Removed `AuthTokenStorage` dep and `e2eKey` read/pass. |
| `lib/domain/use_cases/get_chatbot_session_messages_use_case.dart` | Removed `AuthTokenStorage` dep and `e2eKey` read/pass. |
| `lib/presentation/blocs/ai_assistant/ai_assistant_bloc.dart` | `_decryptField` falls back to storage e2e key on failure and caches it on success. |
| `lib/core/managers/service_locator.dart` | Pass `AuthTokenStorage` to `ChatbotRepositoryImpl`; remove it from the two use cases. |

## Architecture Diagram

```mermaid
sequenceDiagram
    participant UC as UseCase
    participant Repo as ChatbotRepositoryImpl
    participant DS as RemoteDataSource
    participant AI as AuthInterceptor
    participant TRI as TokenRefreshInterceptor
    participant ATS as AuthTokenStorage
    participant BE as Backend

    UC->>Repo: getChatbotSessions(chatbotId)
    Repo->>DS: getChatbotSessions(chatbotId)
    DS->>AI: request (token expired)
    AI->>AI: isAccessTokenExpired() → skip token
    AI->>BE: request (no auth)
    BE-->>DS: 401
    DS->>TRI: onError(401)
    TRI->>TRI: queue request
    TRI->>BE: POST /auth/refresh
    BE-->>TRI: {encrypted_payload} (new tokens + new e2e_key)
    TRI->>ATS: saveTokens + saveE2eKey(newKey)
    TRI->>TRI: retry queued request with new access token
    TRI->>BE: request (new token)
    BE-->>TRI: body encrypted with newKey
    TRI->>Repo: response (decrypted body for top-level payload)
    Repo->>ATS: readE2eKey() → newKey ✅ (fresh, not stale)
    Repo->>Repo: decrypt first_message_preview with newKey ✅
    Repo-->>UC: ApiSuccess(decrypted sessions)
```

## Why This Is the Right Fix

1. **Single source of truth.** The e2e key lives in secure storage and is
   read at the point of use, so it can never be stale. This mirrors what
   `ResponseDecryptionInterceptor` already does for top-level payloads.
2. **No timing assumptions.** The fix does not depend on the order of
   events between the refresh completing, the retry succeeding, and the
   BLoC processing `AiAssistantTokenRefreshed`. Each decryption reads the
   current key.
3. **Minimal surface area.** The repository and use cases get simpler
   (fewer parameters, fewer dependencies). The WebSocket path keeps its
   fast cached-key path and only falls back to storage on failure.
4. **Preserves the existing architecture.** Clean architecture layers are
   respected: the repository owns decryption, the use cases coordinate,
   and the BLoC manages WebSocket lifecycle. No new abstractions are
   introduced.

## Testing Checklist

- [ ] Normal API call with valid token → decrypts with stored key.
- [ ] API call with expired token → refresh → retry → decrypts with the
      rotated key (no `JoseException`).
- [ ] Multiple concurrent API calls with expired token → all queued,
      single refresh, all decrypt with the rotated key.
- [ ] WebSocket `chunk`/`done` arriving during a refresh → fallback to
      storage key succeeds, cached key updated.
- [ ] App restart after refresh → loads rotated key from storage, all
      decryption succeeds (regression check — this already worked).
- [ ] Refresh token also expired → force logout (unchanged behavior).
