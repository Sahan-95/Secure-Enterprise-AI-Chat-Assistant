import '../../core/network/api_result.dart';
import '../../core/storage/chatbot_storage.dart';
import '../entities/chat_message_entity.dart';
import '../repositories/chatbot_repository.dart';

/// Use case that loads the full message history for a selected recent
/// chatbot session.
///
/// The corporate assistant id is read from [ChatbotStorage] because it was
/// already resolved and cached when the AI assistant screen loaded.
///
/// The e2e key used to decrypt the message payload is read from secure
/// storage by the repository at decryption time, so this use case no longer
/// reads or passes the key. This keeps the key fresh even when a token
/// refresh rotates it while a request is in flight.
class GetChatbotSessionMessagesUseCase {
  const GetChatbotSessionMessagesUseCase(
    this._repository,
    this._chatbotStorage,
  );

  final ChatbotRepository _repository;
  final ChatbotStorage _chatbotStorage;

  /// Loads the historical messages for [sessionId].
  ///
  /// Returns an [ApiFailureResult] if the corporate chatbot id is missing.
  Future<ApiResult<List<ChatMessageEntity>>> call({
    required String sessionId,
  }) async {
    final chatbotId = await _chatbotStorage.readCorporateChatbotId();

    if (chatbotId == null || chatbotId.isEmpty) {
      return const ApiFailureResult(
        ApiFailure(
          message: 'Corporate assistant not found. Please try again.',
        ),
      );
    }

    return _repository.getChatbotSessionMessages(
      chatbotId: chatbotId,
      sessionId: sessionId,
    );
  }
}
