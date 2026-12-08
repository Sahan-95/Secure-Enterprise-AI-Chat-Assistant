# Fix: Corporate Chatbot Resolution & Empty Sessions Message

## Date

2026-09-07

## Problem

When the user navigates to the AI assistant screen, the app was failing to find the corporate chatbot because:

1. **Wrong filter field:** `GetCorporateChatbotUseCase` was filtering by `name == 'Corporate_assistant'`, but the actual backend response has `name: "Corporate AI Bot"` and `bot_type: "corporate_chat_assistant_bot"`. This caused the error message **"Corporate assistant not found"** to appear in the drawer instead of the actual sessions list.

2. **Missing `botType` on entity:** `ChatAssistantEntity` did not carry the raw `bot_type` field from the API, making it impossible to filter by bot type at the domain layer.

3. **Incomplete `BotType` enum:** The `BotType` enum only had `conversational` and `configuration` entries, missing `corporate_chat_assistant_bot` and `setup_guide_assistant_bot`.

4. **Misleading empty-state message:** When no sessions existed, the drawer showed the error message "Corporate assistant not found" instead of a user-friendly "There is no chat to display" label.

5. **Missing debug logging:** The `ChatbotRemoteDataSource` had no `developer.log` calls, making it hard to trace API requests and responses in logs.

## Root Cause

The `GetCorporateChatbotUseCase` was filtering by `name` instead of `bot_type`:

```dart
// BEFORE (broken)
final corporateBot = value.data.cast<ChatAssistantEntity?>().firstWhere(
  (bot) => bot?.name == corporateAssistantName, // "Corporate_assistant" — doesn't match
  orElse: () => null,
);
```

The actual API response has:
- `name: "Corporate AI Bot"` (not `"Corporate_assistant"`)
- `bot_type: "corporate_chat_assistant_bot"` (the stable identifier)

## Solution

### 1. Added `botType` to `ChatAssistantEntity`

**File:** `lib/domain/entities/chat_assistant_entity.dart`

Added an optional `botType` field that carries the raw `bot_type` value from the API.

### 2. Updated `ChatbotRepositoryImpl._toEntity` to pass `botType`

**File:** `lib/data/repositories/chatbot_repository_impl.dart`

The `_toEntity` mapper now passes `model.botType` through to the entity.

### 3. Fixed `GetCorporateChatbotUseCase` to filter by `botType`

**File:** `lib/domain/use_cases/get_corporate_chatbot_use_case.dart`

Changed the filter from `name == 'Corporate_assistant'` to `botType == 'corporate_chat_assistant_bot'`, which is the stable, backend-defined identifier.

### 4. Extended `BotType` enum

**File:** `lib/core/utils/enums/bot_type.dart`

Added `corporate` (`corporate_chat_assistant_bot`) and `setupGuide` (`setup_guide_assistant_bot`) entries.

### 5. Updated `_typeLabelFor` in repository

**File:** `lib/data/repositories/chatbot_repository_impl.dart`

Added case labels for the new bot types: `'CORPORATE'` and `'SETUP GUIDE'`.

### 6. Fixed empty sessions message

**File:** `lib/core/utils/constants/app_strings.dart`
**File:** `lib/presentation/widgets/navigation/app_side_drawer.dart`

Added `drawerNoRecentChats = 'There is no chat to display'` and used it in the drawer's empty state instead of the hardcoded `'No recent chats'`.

### 7. Added debug logging

**File:** `lib/data/data_sources/chatbot_remote_data_source.dart`
**File:** `lib/domain/use_cases/get_corporate_chatbot_use_case.dart`
**File:** `lib/domain/use_cases/get_chatbot_sessions_use_case.dart`

Added `developer.log` calls at every step so API requests, responses, and the corporate bot resolution flow are fully traceable in logs.

## Flow After Fix

1. User navigates to AI assistant screen.
2. `AiAssistantBloc._onStarted` kicks off WebSocket connection + `_loadCorporateBot()` in parallel.
3. `_loadCorporateBot()` calls `GetCorporateChatbotUseCase`.
4. `GetCorporateChatbotUseCase` calls `GET /chatbots` (unfiltered) → receives all bots.
5. Filters by `botType == 'corporate_chat_assistant_bot'` → finds `"Corporate AI Bot"` with id `"18f969ea-..."`.
6. Caches the id in `ChatbotStorage`.
7. When the user opens the drawer, `RecentChatsBloc` calls `GetChatbotSessionsUseCase`.
8. `GetChatbotSessionsUseCase` reads the cached chatbot id and calls `GET /chatbots/{chatbot_id}/sessions`.
9. If sessions exist → displayed in drawer. If empty → shows "There is no chat to display".

## Files Changed

| File | Change |
|------|--------|
| `lib/domain/entities/chat_assistant_entity.dart` | Added `botType` field |
| `lib/data/repositories/chatbot_repository_impl.dart` | Pass `botType` in `_toEntity`, added type labels |
| `lib/domain/use_cases/get_corporate_chatbot_use_case.dart` | Filter by `botType` instead of `name`, added logging |
| `lib/core/utils/enums/bot_type.dart` | Added `corporate` and `setupGuide` entries |
| `lib/data/data_sources/chatbot_remote_data_source.dart` | Added `developer.log` calls |
| `lib/domain/use_cases/get_chatbot_sessions_use_case.dart` | Added `developer.log` calls |
| `lib/core/utils/constants/app_strings.dart` | Added `drawerNoRecentChats` |
| `lib/presentation/widgets/navigation/app_side_drawer.dart` | Use `AppStrings.drawerNoRecentChats` |

---

## Fix 2: Nullable `first_message_preview` & `last_active_at` Fields

### Date

2026-09-07

### Problem

After fixing the corporate bot resolution, the drawer was showing **"Something went wrong. Please try again."** instead of the session list. The backend returns sessions where `first_message_preview` can be:

- A JWE-encrypted string (e.g. `eyJhbGciOiJkaXIi...`) — needs E2E decryption
- `null` — session was created but has no messages yet

Similarly, `last_active_at` can be `null` for sessions with no activity.

The `ChatbotSessionModel` declared both fields as non-nullable `String`:

```dart
// BEFORE (broken)
@JsonKey(name: 'first_message_preview')
final String firstMessagePreview;  // throws TypeError when null

@JsonKey(name: 'last_active_at')
final String lastActiveAt;  // throws TypeError when null
```

When `json_serializable`'s generated code did `json['first_message_preview'] as String` on a `null` value, it threw a `TypeError`. This was caught by the generic `catch (e)` in `ChatbotRemoteDataSource.getChatbotSessions`, which returned `ApiFailureResult` with the message `"Something went wrong. Please try again."`.

### Root Cause

The backend response for `/chatbots/{chatbot_id}/sessions` can include sessions where:
- `first_message_preview` is `null` (no messages yet in the session)
- `last_active_at` is `null` (no activity yet)

The model and entity both required these fields as non-nullable, causing JSON deserialization to fail.

### Solution

#### 1. Made `firstMessagePreview` and `lastActiveAt` nullable in the model

**File:** `lib/data/models/chatbot/chatbot_session_model.dart`

Changed both fields from `String` to `String?` and removed `required` from the constructor.

#### 2. Regenerated the `.g.dart` file

**File:** `lib/data/models/chatbot/chatbot_session_model.g.dart`

Changed `as String` → `as String?` for both fields.

#### 3. Made `firstMessagePreview` and `lastActiveAt` nullable in the entity

**File:** `lib/domain/entities/chatbot_session_entity.dart`

Changed both fields to `String?`.

#### 4. Graceful decryption with fallback in repository

**File:** `lib/data/repositories/chatbot_repository_impl.dart`

Updated `_decryptSession` to:
- Skip decryption when `firstMessagePreview` is `null` or empty
- Catch decryption errors per-session and leave `firstMessagePreview` as `null` (instead of failing the whole batch)
- Log decryption failures so they're traceable

```dart
// AFTER (fixed)
if (encryptedPreview != null && encryptedPreview.isNotEmpty) {
  try {
    decryptedPreview = await _e2eDecryptionService.decryptString(
      encryptedPayload: encryptedPreview,
      e2eKey: e2eKey,
    );
  } catch (e) {
    developer.log(
      'Failed to decrypt first_message_preview for session ${session.id}: $e',
      name: 'ChatbotRepositoryImpl',
    );
    // Leave decryptedPreview as null — the UI will show a fallback label.
  }
}
```

#### 5. Updated `ChatbotStorage` to handle nullable fields

**File:** `lib/core/storage/chatbot_storage.dart`

Changed `json['first_message_preview'] as String` → `as String?` and `json['last_active_at'] as String` → `as String?`.

#### 6. Updated `AppSideDrawer` to handle nullable preview

**File:** `lib/presentation/widgets/navigation/app_side_drawer.dart`

Updated the drawer item rendering to use a null-safe check:

```dart
title: (session.firstMessagePreview != null &&
        session.firstMessagePreview!.isNotEmpty)
    ? session.firstMessagePreview!
    : 'Chat session',
```

### Flow After Fix

1. User opens the burger menu (drawer).
2. `RecentChatsBloc` calls `GET /chatbots/{chatbot_id}/sessions`.
3. Backend returns sessions — some with encrypted `first_message_preview`, some with `null`.
4. `ChatbotSessionModel.fromJson` successfully deserializes all sessions (nullable fields).
5. `ChatbotRepositoryImpl._decryptSession` decrypts the JWE previews, skips `null` ones.
6. Sessions with decrypted previews → show the preview text.
7. Sessions where preview is `null` or decryption failed → show fallback label "Chat session".

### Files Changed

| File | Change |
|------|--------|
| `lib/data/models/chatbot/chatbot_session_model.dart` | Made `firstMessagePreview` and `lastActiveAt` nullable |
| `lib/data/models/chatbot/chatbot_session_model.g.dart` | Regenerated with `as String?` casts |
| `lib/domain/entities/chatbot_session_entity.dart` | Made `firstMessagePreview` and `lastActiveAt` nullable |
| `lib/data/repositories/chatbot_repository_impl.dart` | Graceful decryption with null handling and per-session error catch |
| `lib/core/storage/chatbot_storage.dart` | Updated `_sessionFromJson` to use `as String?` |
| `lib/presentation/widgets/navigation/app_side_drawer.dart` | Null-safe `firstMessagePreview` check |