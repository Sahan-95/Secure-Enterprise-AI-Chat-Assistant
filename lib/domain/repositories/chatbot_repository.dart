import '../../core/network/api_result.dart';
import '../../core/utils/enums/bot_type.dart';
import '../entities/chat_assistant_entity.dart';
import '../entities/chat_message_entity.dart';
import '../entities/chatbot_session_entity.dart';
import '../entities/token_status_entity.dart';

/// Repository contract for chatbot operations.
abstract class ChatbotRepository {
  /// Fetches the list of chat assistants for the given [botType].
  Future<ApiResult<List<ChatAssistantEntity>>> getChatbots(BotType botType);

  /// Fetches the full list of chat assistants without filtering by bot type.
  Future<ApiResult<List<ChatAssistantEntity>>> getAllChatbots();

  /// Fetches the chat sessions for the chatbot identified by [chatbotId].
  ///
  /// The `first_message_preview` field of each session is returned as a JWE
  /// compact serialization by the backend and is decrypted by the repository
  /// using the **current** e2e key read from secure storage at decryption
  /// time.
  ///
  /// Reading the key from storage (rather than accepting it as a parameter)
  /// guarantees the key is always up to date — including after a token
  /// refresh that rotates the e2e key. A caller-captured parameter could go
  /// stale if a refresh happens while the request is in flight, causing
  /// decryption to fail with the old key.
  Future<ApiResult<List<ChatbotSessionEntity>>> getChatbotSessions(
    String chatbotId,
  );

  /// Fetches the full message history for the session identified by
  /// [sessionId] under the chatbot identified by [chatbotId].
  ///
  /// The inner `data` field is returned as a JWE compact serialization by
  /// the backend and is decrypted by the repository using the **current**
  /// e2e key read from secure storage at decryption time. See
  /// [getChatbotSessions] for why the key is read from storage rather than
  /// passed in.
  Future<ApiResult<List<ChatMessageEntity>>> getChatbotSessionMessages({
    required String chatbotId,
    required String sessionId,
  });

  /// Fetches the token-credit status for the chatbot identified by
  /// [chatbotId].
  ///
  /// The returned [TokenStatusEntity.exceeded] flag drives whether the
  /// `token_limit_exceeded` banner in the AI assistant stays visible or
  /// is dismissed after the user taps Retry.
  Future<ApiResult<TokenStatusEntity>> getChatbotTokenStatus(
    String chatbotId,
  );
}
