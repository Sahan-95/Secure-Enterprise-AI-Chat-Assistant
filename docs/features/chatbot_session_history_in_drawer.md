# Feature: Chatbot Session History in Side Drawer

## Overview

Display the authenticated user's recent chatbot sessions inside the application's side drawer (burger menu) under the **RECENTS** section. The sessions are fetched from the chatbot backend for the corporate assistant (`Corporate_assistant`) and decrypted transparently by the existing end-to-end (E2E) response decryption layer.

## API Contract

- **Base URL:** `ApiConstants.chatbotsBaseUrl` (`http://localhost:8001`)
- **Endpoint:** `GET /chatbots/:chatbot_id/sessions`
- **Path parameter:** `chatbot_id` — the id of the `Corporate_assistant` bot obtained from `GET /chatbots`.
- **Response shape:** `BaseResponseModel<List<ChatbotSessionModel>>`
  - The response body arrives as an encrypted JWE payload wrapped in `{"encrypted_payload": "<jwe>"}`.
  - The existing `ResponseDecryptionInterceptor` decrypts it before Retrofit deserializes it, so no manual decryption is required in the feature code.

## Data Model

Each session object returned by the backend:

```json
{
  "id": "f5181cd1-7af2-46a9-9a83-197fd8e4ada1",
  "first_message_preview": "We offer the following pricing plans...",
  "last_active_at": "2026-08-19T07:44:22.156827Z",
  "created_at": "2026-08-19T07:44:18.568896Z",
  "is_human_controlled": false,
  "channel": null
}
```

## Clean Architecture Layers

1. **Entity** — `ChatbotSessionEntity`
   - Fields: `id`, `lastMessagePreview`, `lastActiveAt`, `createdAt`, `isHumanControlled`, `channel`.
   - Plain Dart class, no JSON annotations.

2. **Model** — `ChatbotSessionModel`
   - `@JsonSerializable()` data model with snake_case `@JsonKey` mappings.
   - Located in `lib/data/models/chatbot/chatbot_session_model.dart`.

3. **Service** — extend `ChatbotService`
   - Add `@GET('/chatbots/{chatbot_id}/sessions')` method returning `BaseResponseModel<List<ChatbotSessionModel>>`.

4. **Remote Data Source** — extend `ChatbotRemoteDataSource`
   - Add `getChatbotSessions(String chatbotId)` that delegates to the service and maps to `ApiResult<List<ChatbotSessionModel>>`.

5. **Repository Contract** — extend `ChatbotRepository`
   - Add `Future<ApiResult<List<ChatbotSessionEntity>>> getChatbotSessions(String chatbotId)`.

6. **Repository Implementation** — extend `ChatbotRepositoryImpl`
   - Map `ChatbotSessionModel` → `ChatbotSessionEntity`.

7. **Use Case** — `GetChatbotSessionsUseCase`
   - Loads the corporate assistant id from local storage, falls back to `GetCorporateChatbotUseCase` when missing, then fetches sessions.
   - Returns `ApiResult<List<ChatbotSessionEntity>>`.

## Local Persistence

- Create `ChatbotStorage` in `lib/core/storage/chatbot_storage.dart`.
- Persist the corporate assistant id under secure storage key `corporate_chatbot_id`.
- Persist the cached recent sessions list under secure storage key `recent_chat_sessions` as JSON.
- Read on drawer open; write after a successful fetch.

## State Management

- Create `RecentChatsBloc` in `lib/presentation/blocs/recent_chats/`.
  - Event: `RecentChatsRequested`
  - State: `RecentChatsState` with `status`, `sessions`, `errorMessage`.
- The BLoC uses `GetChatbotSessionsUseCase`.

## UI Integration

- Update `AppSideDrawer` to accept a list of `ChatbotSessionEntity` instead of raw strings.
- Each recent item shows the `lastMessagePreview` as the title (fallback to a generic label when empty).
- Tapping a recent item emits the session `id` via `onRecentTap` so the AI assistant screen can use it as `sessionId`.
- `AiAssistantScreen` provides the BLoC to the drawer and persists the loaded corporate bot id via `ChatbotStorage`.

## Refresh on Drawer Open

The drawer must reflect the latest server state every time it is opened, because the user may have started a brand-new chat session since the last fetch.

### Current behaviour

`RecentChatsBloc` is created once inside `AiAssistantScreen` and fetches sessions on initial load. If the user starts a new conversation and then opens the drawer, only the previously loaded sessions are shown; the new session is missing until the screen is rebuilt.

### Desired behaviour

Whenever the user opens the side drawer, the app should call `GET /chatbots/:chatbot_id/sessions` again, merge the fresh list with any locally cached sessions, and update the UI.

### Proposed approach

1. **Trigger refresh from the drawer.**
   - Convert `AppSideDrawer` from a `StatelessWidget` to a `StatefulWidget` so it can dispatch a refresh event when its `initState` runs.
   - In `initState`, call `context.read<RecentChatsBloc>().add(const RecentChatsRequested())`.
   - Flutter creates a new drawer widget state every time the drawer opens, so `initState` runs on every open and naturally triggers a fresh API call.

2. **Preserve existing sessions while refreshing.**
   - `RecentChatsBloc` keeps the current `sessions` list when entering the loading state.
   - If cached sessions exist and the UI currently has none, emit them as an intermediate success so the drawer shows data immediately.
   - On API success, overwrite the list with the server response and cache it.
   - On API failure, keep the existing sessions and clear the loading state so the drawer does not flash.

3. **Loading state.**
   - While refreshing, show a small progress indicator at the top of the recents list only when `recentSessions` is empty.
   - If sessions already exist, the list remains visible during the refresh.

4. **Edge cases.**
   - Avoid duplicate concurrent requests if the user rapidly opens/closes the drawer; the BLoC naturally deduplicates because `emit.forEach`/`on` handlers process one event stream.
   - If the corporate chatbot id is not yet resolved, the refresh should resolve it first (already handled by `GetChatbotSessionsUseCase`).

### Files to update

- `lib/presentation/widgets/navigation/app_side_drawer.dart` — convert to `StatefulWidget` and dispatch `RecentChatsRequested` in `initState`.
- `lib/presentation/blocs/recent_chats/recent_chats_bloc.dart` — preserve existing sessions during refresh and on failure.

## Implementation Checklist

- [ ] Add `chatbotSessions` endpoint constant to `ApiConstants`.
- [ ] Create `ChatbotSessionEntity` in `lib/domain/entities/`.
- [ ] Create `ChatbotSessionModel` in `lib/data/models/chatbot/`.
- [ ] Add `getChatbotSessions` method to `ChatbotService`.
- [ ] Add `getChatbotSessions` method to `ChatbotRemoteDataSource`.
- [ ] Add `getChatbotSessions` to `ChatbotRepository` contract.
- [ ] Implement `getChatbotSessions` in `ChatbotRepositoryImpl`.
- [ ] Create `GetChatbotSessionsUseCase`.
- [ ] Create `ChatbotStorage` for persisting corporate bot id and cached sessions.
- [ ] Create `RecentChatsBloc`, `RecentChatsEvent`, `RecentChatsState`.
- [ ] Register new dependencies in `service_locator.dart`.
- [ ] Update `AppSideDrawer` to display real recent sessions.
- [ ] Wire `RecentChatsBloc` into `AiAssistantScreen` and persist bot id on load.
- [ ] Run `dart run build_runner build --delete-conflicting-outputs`.
- [ ] Run `flutter analyze` and fix any issues.

## Per-Field E2E Decryption

The outer response body is decrypted automatically by `ResponseDecryptionInterceptor`, but the backend also encrypts the sensitive `first_message_preview` field inside each session object as a JWE compact serialization (`dir` + `A256GCM`).

### Approach

1. Add a helper method `decryptString({required String encryptedPayload, required String e2eKey})` to `E2eDecryptionService` that returns the decrypted plaintext `String` instead of a JSON map.
2. The repository (`ChatbotRepositoryImpl`) decrypts `lastMessagePreview` after the model is parsed and before mapping to `ChatbotSessionEntity`.
3. The repository needs the e2e key at data-layer mapping time, so `GetChatbotSessionsUseCase` reads the e2e key from `AuthTokenStorage` and passes it to the repository method.
4. The repository method signature becomes:

   ```dart
   Future<ApiResult<List<ChatbotSessionEntity>>> getChatbotSessions(
     String chatbotId, {
     required String e2eKey,
   });
   ```

5. If decryption fails for a single preview, the repository returns an `ApiFailureResult` with a clear message; alternatively it can fall back to leaving the preview empty. For now we fail fast so the UI can show an error.

## Notes

- Outer response E2E decryption is handled centrally by `ResponseDecryptionInterceptor`.
- Inner `first_message_preview` JWE strings require explicit per-field decryption in the repository using the same e2e key.
- The `sessionId` from a selected recent chat must be passed to the AI assistant BLoC / WebSocket payload so future messages continue the same conversation.
- Keep the UI responsive using existing `ResponsiveHelper` and `AppConstants` spacing helpers.
