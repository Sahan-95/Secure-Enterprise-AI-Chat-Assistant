# Handle Token Limit Exceeded in AI Assistant Chat

## Overview

When the AI backend returns a WebSocket error with `code: "token_limit_exceeded"`,
the app must display a banner above the chat input bar and block all further
chat interactions (sending messages, voice recordings) until the issue is
resolved by an administrator.

The same banner must also appear when the user switches to any recent chat
session while the token-limit state is active.

## WebSocket Error Payload

```json
{
  "type": "error",
  "code": "token_limit_exceeded",
  "message": "You've run out of credits for this billing period. Please contact your administrator for further details."
}
```

## User-Facing Message

> AI chat is currently paused because your company's allocated credits have been used up. Please contact your administrator to renew or increase the credits and resume chatting.

## Implementation Steps

- [x] 1. **AppStrings** — Add the token-limit-exceeded display message to `app_strings.dart`.
- [x] 2. **AiAssistantState** — Add `tokenLimitExceeded` flag (bool) and `tokenLimitMessage` (String?) to `AiAssistantState`; include in `copyWith` and `props`.
- [x] 3. **AiAssistantEvent** — Add `AiAssistantTokenLimitExceeded` event class.
- [x] 4. **AiAssistantBloc** — Register handler for the new event.
- [x] 5. **AiAssistantBloc** — In `_handleWebSocketMessage`, add a `case 'error'` branch that checks for `code == 'token_limit_exceeded'` and dispatches `AiAssistantTokenLimitExceeded`.
- [x] 6. **AiAssistantBloc** — Implement `_onTokenLimitExceeded` handler that sets `tokenLimitExceeded = true`, `tokenLimitMessage`, clears streaming state (`isAwaitingResponse`, `currentStreamingMessageId`).
- [x] 7. **AiAssistantBloc** — In `_onMessageSent`, guard against sending when `tokenLimitExceeded` is true (early return).
- [x] 8. **Widget** — Create `token_limit_banner.dart` in `presentation/widgets/chat/` with suitable colors (warning style using `AppColors.error` / `AppColors.errorLight`).
- [x] 9. **AiAssistantScreen** — Insert the `TokenLimitBanner` just above the `ChatInputBar` (inside the `Column`, after the `Expanded` scroll view and before the input bar `BlocConsumer`).
- [x] 10. **AiAssistantScreen** — Disable the `ChatInputBar` (and voice actions) when `tokenLimitExceeded` is true — hide or disable send/attach/mic buttons.
- [x] 11. **AiAssistantScreen** — Ensure the banner persists across recent-chat switches (state lives in the same BLoC so it naturally persists).
- [x] 12. **Verify** — Run `flutter analyze` to ensure no lint errors.
