# Fix: WebSocket Chunk Decryption Fails After Token Refresh (Old-Key Transition Window)

## Problem

After the access token expired and was transparently refreshed via
`POST /auth/refresh`, **all WebSocket `chunk`/`done` frames failed to decrypt**
with:

```
[AiAssistantBloc] Failed to decrypt chunk.text with cached e2e key; retrying with the key from storage (it may have been rotated by a refresh).
[AiAssistantBloc] StateError (Bad state: E2E decryption failed: JoseException: Could not decrypt`/verify payload)
```

The failure persisted for **every** subsequent frame until the app was
restarted. REST API responses (e.g. loading historical chat messages)
continued to decrypt correctly — only the WebSocket stream was broken.

## Root Cause

The previous fix (`fix_stale_e2e_key_after_token_refresh.md`) added a
**one-shot fallback to secure storage** in `AiAssistantBloc._decryptField`:
when the cached `_e2eKey` failed, it re-read the key from storage and retried.
That fix correctly handled the race where the `AiAssistantTokenRefreshed`
event had not yet updated the cache.

However, it had a **blind spot**: the fallback gave up silently when the
storage key was **identical** to the cached key (`freshKey == key`).

### Why the keys were identical but decryption still failed

The WebSocket connection is established at login with e2e key **A**. When the
access token expires:

1. `TokenRefreshInterceptor` calls `/auth/refresh`, the backend returns a new
   e2e key **B**, and it is persisted to secure storage.
2. `TokenRefreshNotifier` fires → `AiAssistantBloc._onTokenRefreshed` runs →
   it reads key **B** from storage and updates `_e2eKey` to **B**.
3. `ChatWebSocketClient.reauth(newToken)` re-sends the `auth` frame on the
   **same** WebSocket connection. This frame only re-authenticates the
   **access token** — it does **not** re-establish the e2e key context.
4. The backend keeps encrypting `chunk`/`done` frames on this existing
   connection with the **old** key **A** (the key bound to the connection at
   handshake time).

At this point:
- `_e2eKey` (cache) = **B**
- `readE2eKey()` (storage) = **B**
- The frames need key **A** — which has been **discarded**.

So `_decryptField` tries **B** (fails), falls back to storage which returns
**B** again, sees `freshKey == key`, and gives up. No fallback candidate
remains, and every frame is dropped.

### Why REST kept working

`ResponseDecryptionInterceptor` and `ChatbotRepositoryImpl` read the e2e key
from storage **at decryption time**. After the refresh, storage holds **B**,
and the backend encrypts **new REST responses** with **B** (each REST request
is a fresh connection that picks up the current key). So REST decryption
succeeds. Only the long-lived WebSocket connection was bound to the old key.

## Fix

The guiding principle: **retain the previous e2e key as a fallback candidate**
so frames encrypted with the old key during the transition window can still
be decrypted.

### 1. `AiAssistantBloc` — track the previous e2e key

Added a `_previousE2eKey` field that holds the e2e key that was active *before*
the most recent rotation. It is updated in two places:

- **`_onTokenRefreshed`**: when the storage key differs from the cached key,
  the current `_e2eKey` is demoted to `_previousE2eKey` before being replaced
  by the fresh key from storage.
- **`_connect`**: when a new connection is established and the stored key
  differs from the previously cached key, the same demotion happens.

`_disposeWebSocket` clears both fields.

### 2. `AiAssistantBloc._decryptField` — multi-candidate fallback

When the cached key fails, instead of trying only the storage key (and giving
up if it equals the cached key), the method now builds a **deduplicated list
of fallback candidates**:

1. The storage key (if it differs from the cached key).
2. `_previousE2eKey` (if it differs from both the cached key and the storage
   key).

Each candidate is tried in order. The first one that succeeds is promoted
to `_e2eKey` (and the old cache is demoted to `_previousE2eKey`), so
subsequent frames use it directly without re-falling-back. If all candidates
fail, the frame is dropped with a clear log.

This handles both race scenarios:

| Scenario | Cache | Storage | Frame key | Fallback that saves it |
|----------|-------|---------|-----------|------------------------|
| Refresh event not yet processed | A (stale) | B | B | storage key (B) |
| Refresh event processed, old connection still on old key | B | B | A | `_previousE2eKey` (A) |

### 3. `TokenRefreshInterceptor` — diagnostic logging

Added explicit logging around the e2e key persistence step so it is visible
in the console whether:
- A new `e2e_key` was present in the refresh response and was persisted.
- The key actually changed vs. the previously stored key.
- No `e2e_key` was returned (the existing key is kept).

This makes the rotation observable during debugging without having to attach
a debugger.

## Files Changed

| File | Change |
|------|--------|
| `lib/presentation/blocs/ai_assistant/ai_assistant_bloc.dart` | Added `_previousE2eKey`; update it in `_onTokenRefreshed` and `_connect`; rewrote `_decryptField` to try multiple fallback candidates; clear it in `_disposeWebSocket`. |
| `lib/core/network/interceptors/token_refresh_interceptor.dart` | Added diagnostic logging for e2e key rotation/persistence. |

## Architecture Diagram

```mermaid
sequenceDiagram
    participant BE as Backend
    participant TRI as TokenRefreshInterceptor
    participant ATS as AuthTokenStorage
    participant TRN as TokenRefreshNotifier
    participant BLoC as AiAssistantBloc
    participant WS as ChatWebSocketClient

    Note over BLoC,WS: Existing connection uses e2e key A
    BE-->>TRI: 401 (token expired)
    TRI->>BE: POST /auth/refresh
    BE-->>TRI: {access_token, refresh_token, e2e_key: B}
    TRI->>ATS: saveE2eKey(B)
    TRI->>TRN: notifyRefreshed()
    TRN->>BLoC: AiAssistantTokenRefreshed
    BLoC->>ATS: readE2eKey() → B
    BLoC->>BLoC: _previousE2eKey = A; _e2eKey = B
    BLoC->>WS: reauth(newToken) (same connection)
    Note over BE,WS: Backend still encrypts frames with key A
    BE-->>WS: chunk encrypted with A
    WS->>BLoC: {type: chunk, text: <jwe>}
    BLoC->>BLoC: try _e2eKey (B) → fails
    BLoC->>ATS: readE2eKey() → B (same, skipped)
    BLoC->>BLoC: try _previousE2eKey (A) → success ✅
    BLoC->>BLoC: promote A to _e2eKey; demote B to _previousE2eKey
    Note over BLoC: Subsequent frames decrypt with A directly
```

## Why This Is the Right Fix

- **No regression to working functionality**: the storage fallback path (the
  previous fix) is preserved; the previous key is only an *additional*
  candidate tried after storage.
- **Self-healing**: once a fallback candidate succeeds, it is promoted to the
  cache, so subsequent frames decrypt on the first try with no extra storage
  reads.
- **Bounded memory**: only one previous key is retained — there is no
  unbounded key history.
- **Connection-safe**: the WebSocket connection is not torn down, so the
  user's in-flight conversation is not interrupted.
- **REST unaffected**: REST decryption already reads from storage at
  decryption time and is not impacted by these changes.

## Verification

After the fix, the logs for the same scenario should show:

```
[AiAssistantBloc] Failed to decrypt chunk.text with cached e2e key; trying fallback candidates (storage key + previous key).
[AiAssistantBloc] Decryption of chunk.text succeeded with a fallback e2e key; cached key updated.
[AiAssistantBloc] Decrypted chunk: ...
```

And the token refresh logs should show:

```
─── E2E KEY ROTATION ──────────────────────────────
Previous e2e key present: true
E2e key changed: true
New e2e key persisted to secure storage.
───────────────────────────────────────────────────
```
