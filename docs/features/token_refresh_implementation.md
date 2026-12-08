# Token Refresh Implementation Plan

## Overview
Implement automatic access token refresh using Dio interceptors. When the access token expires (15 min default), the interceptor will:
1. Block all outgoing API calls (queue them)
2. Call `POST /auth/refresh` with the refresh token and client public key
3. Decrypt the JWE-encrypted response using the client's private key
4. Store the new access token, refresh token, and e2e key
5. Notify the WebSocket client to re-authenticate with the new token
6. Retry all queued REST requests with the new access token

The user **never needs to log in again** during a session. The refresh flow is
completely transparent — both REST API calls and the WebSocket AI assistant
connection continue working without interruption.

---

## TODO Items

### 1. Add `POST /auth/refresh` endpoint to `ApiConstants` ✅
- [x] Add `static const String refreshToken = '/auth/refresh';` to `ApiConstants`

### 2. Add token expiry tracking to `AuthTokenStorage` ✅
- [x] Add `saveTokenExpiry(DateTime expiry)` — stores the expiry timestamp
- [x] Add `readTokenExpiry()` — returns the stored expiry timestamp
- [x] Add `isAccessTokenExpired()` — returns `true` if current time >= expiry
- [x] Update `saveAccessToken()` to also save the expiry (default: now + 15 min)
- [x] Update `clearTokens()` to also clear the expiry

### 3. Keep client key pair in storage after login ✅
- [x] Remove `await _clientKeyPairManager.invalidate();` from `login_bloc.dart` after successful login
- [x] Move key pair clearing to `AuthSessionManager.logout()` (clears on explicit logout)
- [x] Update `ClientKeyPairManager.invalidate()` docstring — do NOT call after successful login

### 4. Create `TokenRefreshInterceptor` (`lib/core/network/interceptors/token_refresh_interceptor.dart`) ✅
- [x] Extend `Interceptor` from Dio
- [x] Dependencies: `AuthTokenStorage`, `ClientKeyPairStorage`, `JweEncryptionService`, `TokenRefreshNotifier`, `Dio`
- [x] Track a `_isRefreshing` flag to prevent concurrent refresh calls
- [x] Maintain a `_requestQueue` of `(RequestOptions, ErrorInterceptorHandler)` tuples
- [x] Override `onError`:
  - If error is 401 AND the request is NOT the refresh endpoint itself:
    - Add the request to the queue
    - If not already refreshing, trigger `_performTokenRefresh()`
  - If error is 401 AND the request IS the refresh endpoint → pass through (force re-login)
  - Otherwise, pass through to next handler
- [x] Implement `_performTokenRefresh()`:
  - Read `refreshToken` from `AuthTokenStorage`
  - Read `clientPublicKey` from `ClientKeyPairStorage`
  - Create a fresh `Dio` instance (no interceptors) with `ApiConstants.baseUrl`
  - Call `POST /auth/refresh` with `{'client_public_key': clientPublicKey}` and `Authorization: Bearer $refreshToken`
  - **Decrypt the JWE-encrypted response** using `JweEncryptionService.decrypt()` with the client's private key (`fullJwk`)
  - Parse `access_token`, `refresh_token`, `expires_in`, and `e2e_key` from the decrypted JSON
  - Save new tokens + expiry + e2e key to `AuthTokenStorage`
  - Notify `TokenRefreshNotifier` so the WebSocket can re-authenticate
  - On failure: clear tokens, reject all queued requests

### 5. Decrypt the JWE refresh response ✅
- [x] Inject `JweEncryptionService` into `TokenRefreshInterceptor`
- [x] Extract `encrypted_payload` from `response.data['data']`
- [x] Decrypt using `JweEncryptionService.decrypt(jwe: ..., clientPrivateKeyJwk: keyPair.fullJwk)`
- [x] Parse decrypted JSON for `access_token`, `refresh_token`, `expires_in`
- [x] Debug log the decrypted values

### 6. Save e2e key from refresh response ✅
- [x] Read `e2e_key` from the decrypted refresh response JSON
- [x] If present, persist via `AuthTokenStorage.saveE2eKey()`
- [x] This ensures subsequent REST decryption and WebSocket chunk/done decryption use the rotated key

### 7. Create `TokenRefreshNotifier` ✅
- [x] Created in `token_refresh_interceptor.dart`
- [x] Broadcast `StreamController<void>` so multiple listeners can subscribe
- [x] `onTokenRefreshed` stream — emits when a refresh completes
- [x] `notifyRefreshed()` — called by `TokenRefreshInterceptor` after saving new tokens
- [x] `dispose()` — closes the stream controller

### 8. Add `reauth()` to `ChatWebSocketClient` ✅
- [x] Changed `_accessToken` from `final` to mutable
- [x] `reauth(String newAccessToken)` — re-sends the `auth` frame on the existing channel
- [x] Falls back to full `connect()` if the channel has been closed

### 9. Wire `AiAssistantBloc` to re-authenticate on token refresh ✅
- [x] Inject `TokenRefreshNotifier` into the BLoC constructor
- [x] Subscribe to `onTokenRefreshed` in the constructor → dispatches `AiAssistantTokenRefreshed`
- [x] Add `AiAssistantTokenRefreshed` event to `ai_assistant_event.dart`
- [x] Handler `_onTokenRefreshed`:
  - Reads the fresh access token from `AuthTokenStorage`
  - Refreshes the cached `_e2eKey` (in case the backend rotated it)
  - Calls `ChatWebSocketClient.reauth(newToken)` on the active connection
- [x] Cancel `_refreshSubscription` in `close()`

### 10. Update `dio_client.dart` ✅
- [x] Add `ClientKeyPairStorage`, `JweEncryptionService`, and `TokenRefreshNotifier` as parameters
- [x] Pass all dependencies to `TokenRefreshInterceptor`

### 11. Update `service_locator.dart` ✅
- [x] Register `TokenRefreshNotifier` as a lazy singleton (before `Dio`)
- [x] Pass `TokenRefreshNotifier` to `createDioClient()`
- [x] Pass `TokenRefreshNotifier` to `AiAssistantBloc` factory

### 12. Update `AuthInterceptor` ✅
- [x] Check if token is expired before attaching; if expired, skip attaching (let the refresh interceptor handle it)

### 13. Handle logout on refresh failure ✅
- [x] When refresh fails (refresh token expired/invalid), clear all tokens
- [x] Reject all queued requests with "Session expired" message

### 14. Use backend-provided `expires_at` instead of hardcoded 15 minutes ✅
- [x] Add `expires_in` (int?) and `expires_at` (String?) fields to `VerifyLoginOtpResponseModel`
- [x] Add `expiresAt` (DateTime?) field to `VerifyLoginOtpEntity`
- [x] Parse `expires_at` ISO 8601 string → `DateTime` in `AuthRepositoryImpl`
- [x] Pass `data.expiresAt` to `_tokenStorage.saveTokens(expiresAt:)` in `LoginBloc`
- [x] `AuthTokenStorage` already supports `expiresAt` — uses it when provided, falls back to 15 min default
- [x] Regenerate `.g.dart` with `build_runner`

### 15. Testing
- [ ] Test: normal API call with valid token → passes through
- [ ] Test: API call with expired token → queued, refreshed, decrypted, retried
- [ ] Test: multiple concurrent API calls with expired token → all queued, single refresh, all retried
- [ ] Test: refresh token also expired → force logout
- [ ] Test: refresh endpoint itself returns 401 → does not loop infinitely
- [ ] Test: JWE decryption of refresh response succeeds
- [ ] Test: WebSocket re-authenticates after token refresh without disconnection
- [ ] Test: e2e key rotation from refresh response is persisted and used for subsequent decryption
- [ ] Test: user never needs to re-login during a session — refresh is fully transparent

---

## Architecture Diagram

```mermaid
sequenceDiagram
    participant App as REST API Call
    participant TRI as TokenRefreshInterceptor
    participant ATS as AuthTokenStorage
    participant CKS as ClientKeyPairStorage
    participant JWE as JweEncryptionService
    participant TN as TokenRefreshNotifier
    participant RDio as RefreshDio (bare)
    participant BE as Backend
    participant WS as ChatWebSocketClient
    participant BLoC as AiAssistantBloc

    App->>TRI: API call (expired token → 401)
    TRI->>TRI: Queue request

    alt Not already refreshing
        TRI->>ATS: readRefreshToken()
        TRI->>CKS: read client key pair
        TRI->>RDio: POST /auth/refresh
        RDio->>BE: {client_public_key, Bearer refreshToken}
        BE-->>RDio: {data: {encrypted_payload: <jwe>}}
        TRI->>JWE: decrypt(jwe, fullJwk)
        JWE-->>TRI: {access_token, refresh_token, expires_in, e2e_key}
        TRI->>ATS: save tokens + expiry + e2e_key
        TRI->>TN: notifyRefreshed()
        TN->>BLoC: onTokenRefreshed event
        BLoC->>ATS: readAccessToken() (fresh)
        BLoC->>ATS: readE2eKey() (rotated)
        BLoC->>WS: reauth(newAccessToken)
        WS->>BE: {type: auth, token: newAccessToken}
    end

    TRI->>TRI: Retry all queued REST requests with new token
```

## Interceptor Order (Updated)

```
1. TokenRefreshInterceptor  ← catches 401, refreshes, decrypts, notifies, retries
2. AuthInterceptor          ← attaches Bearer token
3. ResponseDecryptionInterceptor ← decrypts encrypted_payload (e2e symmetric)
4. LoggingInterceptor       ← logs request/response
5. ErrorInterceptor         ← maps Dio errors to domain exceptions
```

## Key Design Decisions

1. **Separate Dio for refresh**: The refresh call uses a bare `Dio` instance (no interceptors) to avoid infinite loops.
2. **Queue-based retry**: All concurrent requests that hit 401 are queued and retried after a single refresh call.
3. **Expiry check in AuthInterceptor**: The `AuthInterceptor` checks expiry before attaching the token, so expired tokens never hit the backend (proactive vs reactive).
4. **Client public key from storage**: The `client_public_key` sent in the refresh body is the public JWK stored during login in `ClientKeyPairStorage`.
5. **JWE decryption of refresh response**: The refresh endpoint returns a JWE-encrypted payload (`encrypted_payload`) using the client's public key (RSA-OAEP-256). The interceptor decrypts it using the client's private key (`fullJwk`) via `JweEncryptionService.decrypt()` — the same service used to decrypt the verify-login-otp response.
6. **Keep key pair after login**: The client key pair must remain in secure storage for the entire session so the interceptor can decrypt refresh responses. It is only cleared on explicit logout.
7. **E2e key rotation**: The refresh response may contain a new `e2e_key`. If present, it is persisted to `AuthTokenStorage` so both REST decryption (`ResponseDecryptionInterceptor`) and WebSocket chunk/done decryption (`AiAssistantBloc`) use the rotated key.
8. **WebSocket re-authentication without teardown**: `TokenRefreshNotifier` (a broadcast stream) notifies `AiAssistantBloc` when a refresh completes. The BLoC calls `ChatWebSocketClient.reauth(newToken)` which re-sends the `auth` frame on the existing channel — no teardown/reconnect needed, so the conversation context survives.
9. **No re-login required**: The entire flow is transparent to the user. REST calls are queued and retried; the WebSocket re-authenticates in-place. The user never sees a login screen unless the refresh token itself is expired (which triggers a forced logout).
10. **Backend-provided `expires_at` for token expiry**: The `/auth/verify-login-otp` response now includes `expires_in` (seconds) and `expires_at` (ISO 8601 timestamp). These flow through the model → entity → repository → BLoC chain and are passed to `AuthTokenStorage.saveTokens(expiresAt:)`. When the backend provides an explicit expiry, it is used directly for the `isAccessTokenExpired()` check. When absent (e.g. older backends), `AuthTokenStorage` falls back to its 15-minute default. The same `expires_in` field is also parsed from the `/auth/refresh` decrypted response in `TokenRefreshInterceptor`.