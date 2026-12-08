# Feature: Load Historical Chat Messages from Recent Session

## Overview

When the user taps a recent chat session in the side drawer, the app must load the full conversation history for that session and display it in the AI assistant chat screen. The drawer must also be dismissed so the user is back on the chat screen.

The messages are fetched from the chatbot backend and returned as an encrypted JWE payload. The existing E2E decryption mechanism decrypts the response, and the decrypted payload contains a list of messages plus `is_human_typing` and `is_human_controlled` flags.

## API Contract

- **Base URL:** `ApiConstants.chatbotsBaseUrl` (`http://localhost:8001`)
- **Endpoint:** `GET /chatbots/:chatbot_id/sessions/:session_id/messages`
- **Path parameters:**
  - `chatbot_id` — the id of the `Corporate_assistant` bot obtained from `GET /chatbots` and cached in `ChatbotStorage`.
  - `session_id` — the id of the selected recent chat session from `ChatbotSessionEntity.id`.
- **Response shape:** `BaseResponseModel<ChatSessionMessagesResponseModel>`
  - The response body arrives as an encrypted JWE payload wrapped in `{"encrypted_payload": "<jwe>"}`.
  - The existing `ResponseDecryptionInterceptor` decrypts it before Retrofit deserializes it.

### Decrypted response example

The outer response body is decrypted automatically by `ResponseDecryptionInterceptor`, but the backend also encrypts the nested `data` field (the list of messages) as a JWE compact serialization (`dir` + `A256GCM`). After decrypting that inner JWE, the plaintext is a JSON object whose own `data` key holds the actual message array.

Example after both decryption layers:

```json
{
  "success": true,
  "status_code": 200,
  "data": {
    "data": [
      {
        "id": "e3096a74-f123-4cb2-89f6-c4e7517b62db",
        "role": "user",
        "content": "Can you tell me why we need to use CRM",
        "citations": null,
        "created_at": "2026-08-19T12:13:47.374425+00:00",
        "read_at": null
      },
      {
        "id": "199cf8a9-f755-43ee-b0a0-1c9cbd3456f3",
        "role": "assistant",
        "content": "Implementing a CRM enables your organization...",
        "citations": [
          {
            "file_name": "Marketing_Bot_Knowledge_Base copy.txt"
          }
        ],
        "created_at": "2026-08-19T12:13:51.457084+00:00",
        "read_at": null
      }
    ],
    "is_human_typing": false,
    "is_human_controlled": false
  },
  "error": null
}
```

## Per-Field E2E Decryption

The `data` field of the decrypted outer response is itself a JWE compact serialization. It must be decrypted with the same e2e key used for `first_message_preview`.

### Approach

1. The repository (`ChatbotRepositoryImpl`) receives the e2e key alongside `chatbotId` and `sessionId`.
2. After the remote data source returns `ChatSessionMessagesResponseModel`, decrypt the `data` field using `E2eDecryptionService.decryptString()`.
3. Parse the decrypted string as JSON and deserialize it into a new `ChatSessionMessagesResponseModel`.
4. Map the resulting message list to `ChatMessageEntity` objects.
5. If decryption fails, return an `ApiFailureResult` with a clear message.

### Files to update

- `lib/domain/repositories/chatbot_repository.dart` — add `e2eKey` parameter to `getChatbotSessionMessages`.
- `lib/domain/use_cases/get_chatbot_session_messages_use_case.dart` — read e2e key from `AuthTokenStorage` and pass it to the repository.
- `lib/data/repositories/chatbot_repository_impl.dart` — decrypt the inner `data` JWE before mapping messages.
- `lib/core/managers/service_locator.dart` — no changes needed if the use case already receives `AuthTokenStorage`.

## Clean Architecture Layers

1. **Entity** — `ChatMessageEntity` (already exists)
   - Fields: `id`, `text`, `isFromUser`, `timestamp`, `attachment`.
   - The historical message maps `role == 'user'` to `isFromUser = true`.

2. **Model** — `ChatSessionMessageModel`
   - `@JsonSerializable()` data model with snake_case `@JsonKey` mappings.
   - Fields: `id`, `role`, `content`, `citations`, `createdAt`, `readAt`.
   - Located in `lib/data/models/chatbot/chat_session_message_model.dart`.

3. **Model** — `ChatSessionMessagesResponseModel`
   - `@JsonSerializable()` wrapper for the `data` field of the endpoint.
   - Fields: `data` (`List<ChatSessionMessageModel>`), `isHumanTyping`, `isHumanControlled`.
   - Located in `lib/data/models/chatbot/chat_session_messages_response_model.dart`.

4. **Service** — extend `ChatbotService`
   - Add `@GET(ApiConstants.chatbotSessionMessages)` method returning `BaseResponseModel<ChatSessionMessagesResponseModel>`.

5. **Remote Data Source** — extend `ChatbotRemoteDataSource`
   - Add `getChatbotSessionMessages({required String chatbotId, required String sessionId})` that delegates to the service and maps to `ApiResult<ChatSessionMessagesResponseModel>`.

6. **Repository Contract** — extend `ChatbotRepository`
   - Add `Future<ApiResult<List<ChatMessageEntity>>> getChatbotSessionMessages({required String chatbotId, required String sessionId})`.

7. **Repository Implementation** — extend `ChatbotRepositoryImpl`
   - Decrypt the inner `data` JWE using `E2eDecryptionService.decryptString()`.
   - Parse the decrypted JSON into a `ChatSessionMessagesResponseModel`.
   - Map the message list to `ChatMessageEntity`.
   - Sort messages by `createdAt` ascending before returning.

8. **Use Case** — `GetChatbotSessionMessagesUseCase`
   - Reads the corporate chatbot id from `ChatbotStorage`.
   - Reads the e2e key from `AuthTokenStorage`.
   - Calls `ChatbotRepository.getChatbotSessionMessages`.
   - Returns `ApiResult<List<ChatMessageEntity>>`.

9. **BLoC** — extend `AiAssistantBloc`
   - Add event `AiAssistantSessionSelected(sessionId)`.
   - On selection:
     - Close the WebSocket connection if open (we are entering a read-only/historical view).
     - Emit a loading state that preserves the current messages if any.
     - Call `GetChatbotSessionMessagesUseCase`.
     - On success, replace `messages` with the historical list and set `sessionId`.
     - On failure, emit an error message and keep the existing messages.

10. **UI** — `AiAssistantScreen`
    - When a recent session is tapped in `AppSideDrawer`, call `Navigator.of(context).pop()` to close the drawer.
    - Then dispatch `AiAssistantSessionSelected(sessionId)` to the `AiAssistantBloc`.

## Local Persistence

- No new persistence is required for the messages themselves; they are loaded on demand.
- The corporate chatbot id is already cached in `ChatbotStorage` under `corporate_chatbot_id`.
- The selected session id becomes the active `sessionId` in `AiAssistantState` so subsequent WebSocket messages continue the same conversation if the user sends a new message.

## State Management

- `AiAssistantBloc` handles `AiAssistantSessionSelected`.
- The state transition:
  - `messages` is replaced with the loaded history.
  - `sessionId` is set to the selected session id.
  - `currentStreamingMessageId` is cleared.
  - `isAwaitingResponse` is false.
  - `connectionStatus` can remain as-is or be set to `disconnected` because the WebSocket is not needed while viewing history.

## UI Integration

- `AppSideDrawer.onRecentTap` receives the session id.
- `AiAssistantScreen` closes the drawer and dispatches the selection event.
- The chat list rebuilds with the historical messages.
- The input bar remains available so the user can continue the conversation.

## Implementation Checklist

- [x] Add `chatbotSessionMessages` endpoint constant to `ApiConstants`.
- [x] Create `ChatSessionMessageModel` in `lib/data/models/chatbot/`.
- [x] Create `ChatSessionMessagesResponseModel` in `lib/data/models/chatbot/`.
- [x] Add `getChatbotSessionMessages` method to `ChatbotService`.
- [x] Add `getChatbotSessionMessages` method to `ChatbotRemoteDataSource`.
- [x] Add `getChatbotSessionMessages` to `ChatbotRepository` contract.
- [ ] Implement per-field E2E decryption in `ChatbotRepositoryImpl`.
- [ ] Update `GetChatbotSessionMessagesUseCase` to read and pass e2e key.
- [x] Create `GetChatbotSessionMessagesUseCase`.
- [x] Add `AiAssistantSessionSelected` event to `AiAssistantEvent`.
- [x] Handle `AiAssistantSessionSelected` in `AiAssistantBloc`.
- [x] Wire `onRecentTap` in `AiAssistantScreen` to close drawer and dispatch event.
- [x] Register new use case in `service_locator.dart`.
- [ ] Run `dart run build_runner build --delete-conflicting-outputs`.
- [ ] Run `flutter analyze` and fix any issues.

## TODO

- [ ] Add debug logging in `ChatbotRepositoryImpl` after the inner `data` JWE is successfully decrypted with the e2e key.
- [ ] Ensure `ChatMessageEntity` mapping sets `isFromUser = true` when `role == 'user'` and `isFromUser = false` when `role == 'assistant'`.
- [ ] Verify `AiAssistantBloc` replaces the current message list with the loaded historical messages and sets the active `sessionId`.
- [ ] Confirm `AiAssistantScreen` closes the drawer and dispatches `AiAssistantSessionSelected(sessionId)` on recent-chat tap.
- [ ] Validate that historical user messages render with the user icon and assistant messages render with the AI bot icon, matching the existing send/receive UI style.
- [ ] Run code generation, analyze, and test the flow end-to-end.

## Notes

- The outer response E2E decryption is handled centrally by `ResponseDecryptionInterceptor`.
- The inner `data` field of the `/chatbots/:chatbot_id/sessions/:session_id/messages` response is itself a JWE compact serialization and must be decrypted with the e2e key before the message list can be parsed.
- The `content` field is plaintext after the inner decryption; no further per-field decryption is required based on the provided sample.
- Messages must be sorted by `created_at` ascending before display so the conversation reads top-to-bottom.
- Citations are ignored for now because `ChatMessageEntity` does not yet support them; they can be added later.
- When continuing a loaded session, the WebSocket `session_id` field must be set to the selected session id so the backend resumes the same conversation.
