# Token Status Retry — `GET /chatbots/{chatbot_id}/token-status`

## Overview

When the user taps the **Retry** button in the `TokenLimitBanner`, the app
calls the backend `GET /chatbots/{chatbot_id}/token-status` endpoint (on the
chatbots base URL `ApiConstants.chatbotsBaseUrl`) and inspects the returned
`exceeded` boolean:

- `exceeded == true` → keep showing the banner, keep chat blocked.
- `exceeded == false` → hide the banner, clear the `tokenLimitExceeded`
  state, re-enable the chat input bar so the user can continue chatting.

## Backend Response

```json
{
  "success": true,
  "status_code": 200,
  "data": {
    "exceeded": true,
    "credits_used": 20.0,
    "max_credits": 20.0,
    "credits_available": 0.0,
    "percentage": 100.0
  },
  "error": null
}
```

## Architecture (mirrors existing `/chatbots` flow)

Data layer → Domain layer → Presentation layer (BLoC), wired in
`service_locator.dart`, generated via `build_runner`.

## Implementation Steps

- [x] 1. **ApiConstants** — Add `chatbotTokenStatus` path constant
       `/chatbots/{chatbot_id}/token-status`.
- [x] 2. **Data model** — Create `token_status_model.dart` in
       `lib/data/models/chatbot/` with fields `exceeded`, `creditsUsed`,
       `maxCredits`, `creditsAvailable`, `percentage`. Annotate with
       `@JsonSerializable()` and run `build_runner`.
- [x] 3. **Retrofit service** — Add `getChatbotTokenStatus(chatbotId)` to
       `ChatbotService` returning `BaseResponseModel<TokenStatusModel>`.
       Run `build_runner` to regenerate `chatbot_service.g.dart`.
- [x] 4. **Remote data source** — Add `getChatbotTokenStatus(String
       chatbotId)` to `ChatbotRemoteDataSource` returning
       `ApiResult<TokenStatusModel>`.
- [x] 5. **Domain entity** — Create `token_status_entity.dart` in
       `lib/domain/entities/` with the same fields as the model.
- [x] 6. **Repository contract** — Add
       `getChatbotTokenStatus(String chatbotId)` to `ChatbotRepository`
       returning `ApiResult<TokenStatusEntity>`.
- [x] 7. **Repository impl** — Implement the new method in
       `ChatbotRepositoryImpl`, mapping the data model to the entity.
- [x] 8. **Use case** — Create `get_chatbot_token_status_use_case.dart`
       in `lib/domain/use_cases/`.
- [x] 9. **Service locator** — Register the new use case in
       `service_locator.dart`.
- [x] 10. **AiAssistantEvent** — Add
        `AiAssistantRetryTokenStatusRequested` event.
- [x] 11. **AiAssistantBloc** — Inject the use case, register the event
        handler, call the API on retry, and update `tokenLimitExceeded`
        (keep it `true` if `exceeded`, set `false` otherwise). Manage a
        `retryingTokenStatus` flag so the UI can show a loading state on
        the Retry button.
- [x] 12. **State** — Add `retryingTokenStatus` bool to
        `AiAssistantState` (with `copyWith` + `props`).
- [x] 13. **TokenLimitBanner** — Accept `onRetry` + `isRetrying` props and
        wire the Retry button to dispatch the event; disable the button
        and show a spinner while loading.
- [x] 14. **AiAssistantScreen** — Pass `onRetry` and `isRetrying` from
        the BLoC into the `TokenLimitBanner`.
- [x] 15. **Verify** — Run `flutter analyze` and `build_runner` cleanly.
