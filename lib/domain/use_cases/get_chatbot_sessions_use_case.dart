import 'dart:developer' as developer;

import '../../core/network/api_result.dart';
import '../../core/storage/chatbot_storage.dart';
import '../entities/chatbot_session_entity.dart';
import '../repositories/chatbot_repository.dart';
import 'get_corporate_chatbot_use_case.dart';

/// Use case that fetches the recent chat sessions for the corporate
/// assistant.
///
/// The corporate assistant id is resolved in the following order:
/// 1. Locally cached id from [ChatbotStorage] (fastest, no network).
/// 2. Fetched from `GET /chatbots` via [GetCorporateChatbotUseCase].
///
/// The resolved id is cached for subsequent calls.
///
/// The e2e key used to decrypt `first_message_preview` fields is read from
/// secure storage by the repository at decryption time, so this use case no
/// longer reads or passes the key. This keeps the key fresh even when a
/// token refresh rotates it while a request is in flight.
class GetChatbotSessionsUseCase {
  const GetChatbotSessionsUseCase(
    this._repository,
    this._getCorporateChatbotUseCase,
  );

  final ChatbotRepository _repository;
  final GetCorporateChatbotUseCase _getCorporateChatbotUseCase;

  /// Fetches recent chat sessions for the corporate assistant.
  ///
  /// [chatbotStorage] is injected per-call so the use case remains a pure
  /// domain coordinator and the storage implementation can be swapped.
  Future<ApiResult<List<ChatbotSessionEntity>>> call({
    required ChatbotStorage chatbotStorage,
  }) async {
    developer.log(
      'Fetching chat sessions...',
      name: 'GetChatbotSessionsUseCase',
    );

    String? chatbotId = await chatbotStorage.readCorporateChatbotId();

    if (chatbotId == null || chatbotId.isEmpty) {
      developer.log(
        'Chatbot ID not cached, fetching from /chatbots...',
        name: 'GetChatbotSessionsUseCase',
      );
      final corporateResult = await _getCorporateChatbotUseCase();

      switch (corporateResult) {
        case ApiSuccess(:final data):
          chatbotId = data.id;
          await chatbotStorage.saveCorporateChatbotId(chatbotId);
          developer.log(
            'Corporate chatbot ID resolved and cached: $chatbotId',
            name: 'GetChatbotSessionsUseCase',
          );
        case ApiFailureResult(:final error):
          developer.log(
            'Failed to resolve corporate chatbot: ${error.message}',
            name: 'GetChatbotSessionsUseCase',
          );
          return ApiFailureResult(error);
      }
    } else {
      developer.log(
        'Using cached chatbot ID: $chatbotId',
        name: 'GetChatbotSessionsUseCase',
      );
    }

    developer.log(
      'Fetching sessions for chatbot $chatbotId...',
      name: 'GetChatbotSessionsUseCase',
    );
    return _repository.getChatbotSessions(chatbotId);
  }
}
