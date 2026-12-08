# Fix: Premature Token Refresh on First Login & App Restart

## Problem Summary

After a successful OTP login, the app immediately calls `POST /auth/refresh` to refresh the access token — even though the token is brand new and still valid. The same unnecessary refresh happens on every app restart.

### Expected Flow

1. User logs in with OTP → backend returns `access_token`, `refresh_token`, `e2e_key`, and `expires_at`
2. Tokens are stored in secure storage
3. AI assistant screen opens → `GET /chatbots` fetches the corporate assistant ID
4. WebSocket connects with the access token → `{type: connected}`
5. **`POST /auth/refresh` should only be called when the access token is expired (or about to expire)**

### Actual (Broken) Flow

1. Login succeeds → tokens stored
2. `GET /chatbots` goes out **without** an `Authorization` header
3. Backend returns 401 → `TokenRefreshInterceptor` triggers an unnecessary refresh
4. WebSocket re-authenticates with the new token
5. Same cycle repeats on every app restart

## Root Cause

The `AuthInterceptor.onRequest` method was calling `isAccessTokenExpired()` **before** attaching the token. When this check returned `true` (even for a valid token), the interceptor skipped attaching the `Authorization` header entirely. The request hit the backend without auth → 401 → `TokenRefreshInterceptor` triggered a full token refresh.

**Why did `isAccessTokenExpired()` return `true` for a fresh token?**

- The backend's login response may not include an `expires_at` field → `AuthTokenStorage` falls back to a 15-minute default, but if `FlutterSecureStorage` has intermittent read failures (common on iOS simulators), `readTokenExpiry()` returns `null` → `isAccessTokenExpired()` treats this as "expired".
- Even when the expiry is correctly stored, the proactive check was an anti-pattern: it introduced a second source of truth (local clock + secure storage) that could disagree with the backend's actual token validity.

## Fix Applied — Proactive Refresh with Single Source of Truth

### Architecture

The fix introduces a **centralised `TokenRefreshService`** that is the single source of truth for refreshing the access token. Both the proactive refresh (before a request) and the reactive refresh (on 401) go through this service, so concurrent refresh attempts are coalesced into a single network call.

```mermaid
flowchart LR
    A[Request outgoing] --> B{Token expiring soon?}
    B -- Yes --> C[TokenRefreshService.refreshIfNeeded]
    B -- No --> D[Attach token & send]
    C --> E{Refresh in flight?}
    E -- Yes --> F[Await existing refresh]
    E -- No --> G[POST /auth/refresh]
    F --> H[Attach new token & send]
    G --> H
    D --> I[Backend]
    H --> I
    I -- 401 --> J[TokenRefreshInterceptor]
    J --> C
```

### Key Changes

#### 1. New: `lib/core/network/services/token_refresh_service.dart`

- **`TokenRefreshService`** — Centralised refresh logic with a `Completer`-based lock (`_inFlightRefresh`) so concurrent refresh attempts coalesce into a single `POST /auth/refresh` call.
- **`TokenRefreshResult`** — Sealed class (`TokenRefreshSuccess` / `TokenRefreshFailure`) for type-safe refresh outcomes.
- **`TokenRefreshNotifier`** — Moved here from `token_refresh_interceptor.dart`; broadcasts refresh events to listeners (e.g. `AiAssistantBloc` for WebSocket re-auth).
- **`TokenRefreshException`** — Moved here from `token_refresh_interceptor.dart`.

#### 2. Modified: `lib/core/network/interceptors/auth_interceptor.dart`

**Before (broken):**
```dart
final isExpired = await _tokenStorage.isAccessTokenExpired();
if (isExpired) {
  handler.next(options); // ← skips token → 401 → unnecessary refresh
  return;
}
final token = await _tokenStorage.readAccessToken();
```

**After (fixed):**
```dart
if (!isRefreshEndpoint) {
  final expiringSoon = await _tokenStorage.isAccessTokenExpiringSoon();
  if (expiringSoon) {
    final result = await _refreshService.refreshIfNeeded();
    if (result is TokenRefreshSuccess) {
      options.headers['Authorization'] = 'Bearer ${result.accessToken}';
      handler.next(options);
      return;
    }
  }
}
final token = await _tokenStorage.readAccessToken();
```

- **Proactive refresh**: Before attaching the token, checks `isAccessTokenExpiringSoon()`. If the token is about to expire (within `refreshBuffer`), it refreshes **before** the request is sent.
- **Always attaches the token** when available — no more skipped `Authorization` headers.
- **Reactive fallback**: If the token expires between the check and the request reaching the backend (clock skew), the backend returns 401 → `TokenRefreshInterceptor` handles it.

#### 3. Modified: `lib/core/network/interceptors/token_refresh_interceptor.dart`

- Now delegates the actual refresh to `TokenRefreshService` instead of duplicating the logic.
- Still handles the 401 → queue → refresh → retry flow.
- The `_isRefreshing` flag is removed — the service's `Completer`-based lock handles concurrency.

#### 4. Modified: `lib/core/storage/auth_token_storage.dart`

- Added `refreshBuffer` (30 seconds) — safety margin applied before the recorded expiry.
- Added `isAccessTokenExpiringSoon()` — returns `true` when the token is expired **or** will expire within `refreshBuffer`. This is the proactive-refresh check.

#### 5. Modified: `lib/core/network/dio_client.dart`

- Creates a `TokenRefreshService` instance and passes it to both `TokenRefreshInterceptor` and `AuthInterceptor`.

### Why This Is the Correct Approach

| Approach | Pros | Cons |
|---|---|---|
| **Old: proactive check + skip token** | None — caused the bug | False positives → unnecessary refreshes |
| **New: proactive refresh + always attach** | Single source of truth, no spurious refreshes, token never expires in flight | One refresh call when token is near expiry (expected) |

The new approach follows the standard OAuth2 pattern:
- **Proactive refresh** before the token expires (within a 30-second buffer).
- **Reactive refresh** as a fallback if the backend returns 401 (clock skew).
- **Single refresh service** with a lock to prevent concurrent refresh calls.

## Todo Items

- [x] **Identify root cause**: `AuthInterceptor` proactively checks `isAccessTokenExpired()` and skips token attachment when it incorrectly returns `true`
- [x] **Create `TokenRefreshService`**: Centralised refresh logic with a `Completer`-based lock to coalesce concurrent refresh attempts
- [x] **Update `AuthInterceptor`**: Proactively refresh via `TokenRefreshService` when the token is about to expire; always attach the token
- [x] **Refactor `TokenRefreshInterceptor`**: Delegate refresh to `TokenRefreshService` instead of duplicating logic
- [x] **Add `isAccessTokenExpiringSoon()`**: New method in `AuthTokenStorage` with a 30-second `refreshBuffer`
- [x] **Wire up dependencies**: Update `dio_client.dart` and `service_locator.dart` to use the new service
- [x] **Move `TokenRefreshNotifier` and `TokenRefreshException`**: Relocated to `token_refresh_service.dart` for cohesion
- [ ] **Test on iOS simulator**: Verify first-login flow no longer triggers unnecessary refresh
- [ ] **Test on Android**: Verify same fix works across platforms
- [ ] **Test app restart**: Cold-start the app and confirm no spurious refresh
- [ ] **Test genuine expiry**: Let a token actually expire and confirm the proactive refresh fires correctly
- [ ] **Test concurrent requests**: Fire multiple requests as the token expires and confirm only one refresh call is made
- [ ] **Verify WebSocket re-auth**: After a genuine refresh, confirm the WebSocket re-authenticates with the new token

## Files Changed

| File | Change |
|---|---|
| `lib/core/network/services/token_refresh_service.dart` | **New** — Centralised refresh service with lock, `TokenRefreshResult`, `TokenRefreshNotifier`, `TokenRefreshException` |
| `lib/core/network/interceptors/auth_interceptor.dart` | Proactive refresh via `TokenRefreshService`; always attach token |
| `lib/core/network/interceptors/token_refresh_interceptor.dart` | Delegates refresh to `TokenRefreshService`; removed duplicate logic |
| `lib/core/network/dio_client.dart` | Creates `TokenRefreshService` and passes to both interceptors |
| `lib/core/storage/auth_token_storage.dart` | Added `refreshBuffer` and `isAccessTokenExpiringSoon()` |
| `lib/core/managers/service_locator.dart` | Updated import path for `TokenRefreshNotifier` |
| `lib/presentation/blocs/ai_assistant/ai_assistant_bloc.dart` | Updated import path for `TokenRefreshNotifier` |

## Related Documentation

- `docs/features/token_refresh_implementation.md` — Original token refresh implementation
- `docs/features/fix_stale_e2e_key_after_token_refresh.md` — E2E key rotation during refresh
- `docs/features/fix_websocket_decryption_after_token_refresh.md` — WebSocket decryption after refresh
