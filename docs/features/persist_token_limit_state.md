# Persist & Restore Token-Limit-Exceeded State Across App Restarts

## Problem

When the token limit is exceeded during a chat session, the banner shows
correctly. But if the user **closes the app and re-opens it** (auto-login),
or starts a **new chat**, the banner is gone because `tokenLimitExceeded`
was only held in the in-memory BLoC state — there's no way for the fresh
BLoC instance to know the credits are still exhausted.

## Solution

Persist the `tokenLimitExceeded` flag in `ChatbotStorage` (secure storage,
same place we already store the corporate chatbot id). Then:

1. **On app start** (`AiAssistantStarted`) — after `_loadCorporateBot()`
   resolves the bot id, read the persisted flag. If `true`, call
   `GET /chatbots/{chatbot_id}/token-status`:
   - `exceeded == false` → credits restored → clear persisted flag +
     dismiss banner.
   - `exceeded == true` → still exhausted → show banner + block chat.

2. **On new chat** (`AiAssistantNewChatStarted`) — same logic: if the
   persisted flag is `true`, call the token-status API after
   `_loadCorporateBot()`.

3. **During chat** (WebSocket `token_limit_exceeded`) — set the flag in
   state **and** persist it, so the next app open knows to re-check.

4. **On successful retry** (Retry button → `exceeded == false`) — clear
   the persisted flag so the next app open skips the API call.

5. If the persisted flag is `false` (or absent) on start, **do not** call
   the token-status API — the credits are not exceeded, so no need to
   check. The WebSocket will notify us if the limit is hit during chat.

## Implementation Steps

- [x] 1. **ChatbotStorage** — Add `saveTokenLimitExceeded(bool)` and
       `readTokenLimitExceeded()` + `clearTokenLimitExceeded()` methods.
- [x] 2. **AiAssistantBloc** — In `_onTokenLimitExceeded`, persist the
       flag via `ChatbotStorage`.
- [x] 3. **AiAssistantBloc** — In `_onRetryTokenStatusRequested`, when
       `exceeded == false`, clear the persisted flag.
- [x] 4. **AiAssistantBloc** — Extract a `_checkTokenStatusIfNeeded`
       helper that reads the persisted flag, calls the token-status API
       if `true`, and emits the appropriate state.
- [x] 5. **AiAssistantBloc** — Call `_checkTokenStatusIfNeeded` in
       `_onStarted` (after `_loadCorporateBot`) and in
       `_onNewChatStarted` (after `_loadCorporateBot`).
- [x] 6. **Verify** — `flutter analyze` passes cleanly.
