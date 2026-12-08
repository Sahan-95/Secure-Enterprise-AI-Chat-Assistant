import 'dart:convert';
import 'dart:developer' as developer;

import '../../core/network/api_result.dart';
import '../../core/security/e2e_decryption_service.dart';
import '../../core/storage/auth_token_storage.dart';
import '../../core/utils/enums/bot_type.dart';
import '../../core/utils/enums/service_status.dart';
import '../../domain/entities/chat_assistant_entity.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/entities/chatbot_session_entity.dart';
import '../../domain/entities/token_status_entity.dart';
import '../../domain/repositories/chatbot_repository.dart';
import '../data_sources/chatbot_remote_data_source.dart';
import '../models/chatbot/chat_session_message_model.dart';
import '../models/chatbot/chatbot_list_data_model.dart';
import '../models/chatbot/chatbot_model.dart';
import '../models/chatbot/chatbot_session_model.dart';
import '../models/chatbot/token_status_model.dart';

/// Concrete implementation of [ChatbotRepository].
///
/// Maps data models to domain entities and delegates network work to the
/// remote data source, mirroring the pattern used by [AuthRepositoryImpl].
///
/// **E2E key handling:** the e2e key used to decrypt field-level JWE payloads
/// (`first_message_preview`, session message `data`) is read from
/// [AuthTokenStorage] **at decryption time** rather than accepted as a
/// caller-supplied parameter. This is critical because a token refresh that
/// happens while a request is in flight can rotate the e2e key in storage;
/// a key captured before the call would be stale and fail to decrypt the
/// response. Reading from storage guarantees the current key is always
/// used, exactly as [ResponseDecryptionInterceptor] already does for
/// top-level `encrypted_payload` bodies.
class ChatbotRepositoryImpl implements ChatbotRepository {
  const ChatbotRepositoryImpl(
    this._remoteDataSource,
    this._e2eDecryptionService,
    this._tokenStorage,
  );

  final ChatbotRemoteDataSource _remoteDataSource;
  final E2eDecryptionService _e2eDecryptionService;
  final AuthTokenStorage _tokenStorage;

  @override
  Future<ApiResult<List<ChatAssistantEntity>>> getChatbots(
    BotType botType,
  ) async {
    final result = await _remoteDataSource.getChatbots(botType.queryParam);
    return _mapChatbotResult(result);
  }

  @override
  Future<ApiResult<List<ChatAssistantEntity>>> getAllChatbots() async {
    final result = await _remoteDataSource.getAllChatbots();
    return _mapChatbotResult(result);
  }

  @override
  Future<ApiResult<List<ChatbotSessionEntity>>> getChatbotSessions(
    String chatbotId,
  ) async {
    final result = await _remoteDataSource.getChatbotSessions(chatbotId);

    switch (result) {
      case ApiSuccess(:final data):
        try {
          // Read the e2e key at decryption time so a key rotated by a token
          // refresh that happened while this request was in flight is used
          // instead of a stale snapshot.
          final e2eKey = await _readE2eKey();
          if (e2eKey == null) {
            return const ApiFailureResult(
              ApiFailure(
                message:
                    'End-to-end encryption key not found. Please log in again.',
              ),
            );
          }

          final decryptedSessions = await Future.wait(
            data.map((session) => _decryptSession(session, e2eKey)),
          );
          return ApiSuccess(decryptedSessions);
        } catch (e) {
          return ApiFailureResult(
            ApiFailure(
              message: 'Failed to decrypt chat previews: $e',
            ),
          );
        }
      case ApiFailureResult(:final error):
        return ApiFailureResult(error);
    }
  }

  /// Decrypts the `first_message_preview` field of [session] using [e2eKey]
  /// and maps the result to a domain entity.
  ///
  /// If [session.firstMessagePreview] is `null` or empty, decryption is
  /// skipped and the entity's `firstMessagePreview` remains `null`.
  Future<ChatbotSessionEntity> _decryptSession(
    ChatbotSessionModel session,
    String e2eKey,
  ) async {
    final encryptedPreview = session.firstMessagePreview;

    String? decryptedPreview;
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

    return _sessionToEntity(
      ChatbotSessionModel(
        id: session.id,
        firstMessagePreview: decryptedPreview,
        lastActiveAt: session.lastActiveAt,
        createdAt: session.createdAt,
        isHumanControlled: session.isHumanControlled,
        channel: session.channel,
      ),
    );
  }

  ApiResult<List<ChatAssistantEntity>> _mapChatbotResult(
    ApiResult<ChatbotListDataModel> result,
  ) {
    return result.map(
      success: (value) => ApiSuccess(
        value.data.items.map(_toEntity).toList(growable: false),
      ),
      failure: (value) => ApiFailureResult(value.error),
    );
  }

  /// Maps a [ChatbotModel] to a domain [ChatAssistantEntity].
  ///
  /// The backend does not return a "last message" (there is no conversation
  /// history yet), so the [ChatbotModel.welcomeMessage] is used as the
  /// preview text shown on the card.
  ChatAssistantEntity _toEntity(ChatbotModel model) {
    return ChatAssistantEntity(
      id: model.id,
      name: model.name,
      typeLabel: _typeLabelFor(model.botType),
      lastMessage: model.welcomeMessage,
      status: model.isActive ? ServiceStatus.active : ServiceStatus.stopped,
      iconData: null,
      welcomeMessage: model.welcomeMessage,
      themeColor: model.themeColor,
      tone: model.tone,
      isActive: model.isActive,
      botType: model.botType,
    );
  }

  /// Maps a [ChatbotSessionModel] to a domain [ChatbotSessionEntity].
  ChatbotSessionEntity _sessionToEntity(ChatbotSessionModel model) {
    return ChatbotSessionEntity(
      id: model.id,
      firstMessagePreview: model.firstMessagePreview,
      lastActiveAt: model.lastActiveAt,
      createdAt: model.createdAt,
      isHumanControlled: model.isHumanControlled,
      channel: model.channel,
    );
  }

  @override
  Future<ApiResult<List<ChatMessageEntity>>> getChatbotSessionMessages({
    required String chatbotId,
    required String sessionId,
  }) async {
    final result = await _remoteDataSource.getChatbotSessionMessages(
      chatbotId: chatbotId,
      sessionId: sessionId,
    );

    switch (result) {
      case ApiSuccess(:final data):
        try {
          // Read the e2e key at decryption time so a key rotated by a token
          // refresh that happened while this request was in flight is used
          // instead of a stale snapshot.
          final e2eKey = await _readE2eKey();
          if (e2eKey == null) {
            return const ApiFailureResult(
              ApiFailure(
                message:
                    'End-to-end encryption key not found. Please log in again.',
              ),
            );
          }

          final decryptedJson = await _e2eDecryptionService.decryptString(
            encryptedPayload: data,
            e2eKey: e2eKey,
          );
          developer.log(
            'Decrypted chat session messages payload: $decryptedJson',
            name: 'ChatbotRepositoryImpl',
          );

          // The decrypted payload is a plain JSON array of message objects
          // — e.g. [{"id": "...", "role": "user", "content": "...", ...}, ...]
          // — not wrapped in an outer object. Decoding it as a Map here
          // would throw a cast error, so it must be decoded as a List.
          final decoded = jsonDecode(decryptedJson) as List<dynamic>;
          final messages = decoded
              .map(
                (item) => ChatSessionMessageModel.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .map(_messageToEntity)
              .toList();
          messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          return ApiSuccess(messages);
        } catch (e) {
          return ApiFailureResult(
            ApiFailure(
              message: 'Failed to decrypt chat history: $e',
            ),
          );
        }
      case ApiFailureResult(:final error):
        return ApiFailureResult(error);
    }
  }

  @override
  Future<ApiResult<TokenStatusEntity>> getChatbotTokenStatus(
    String chatbotId,
  ) async {
    final result = await _remoteDataSource.getChatbotTokenStatus(chatbotId);

    return result.map(
      success: (value) =>
          ApiSuccess(_tokenStatusToEntity(value.data)),
      failure: (value) => ApiFailureResult(value.error),
    );
  }

  /// Maps a [TokenStatusModel] to a domain [TokenStatusEntity].
  TokenStatusEntity _tokenStatusToEntity(TokenStatusModel model) {
    return TokenStatusEntity(
      exceeded: model.exceeded,
      creditsUsed: model.creditsUsed,
      maxCredits: model.maxCredits,
      creditsAvailable: model.creditsAvailable,
      percentage: model.percentage,
    );
  }

  /// Reads the current e2e key from secure storage.
  ///
  /// Returns `null` when no key is stored (e.g. the user is not logged in).
  /// Reading at decryption time — rather than capturing the key before the
  /// network call — guarantees the key is current even if a token refresh
  /// rotated it while the request was in flight.
  Future<String?> _readE2eKey() => _tokenStorage.readE2eKey();

  /// Maps a [ChatSessionMessageModel] to a domain [ChatMessageEntity].
  ChatMessageEntity _messageToEntity(ChatSessionMessageModel model) {
    return ChatMessageEntity(
      id: model.id,
      text: model.content,
      isFromUser: model.role == 'user',
      timestamp: DateTime.tryParse(model.createdAt) ?? DateTime.now(),
    );
  }

  /// Derives the short, human-readable type label shown on the card from the
  /// raw `bot_type` returned by the API.
  String _typeLabelFor(String botType) {
    switch (botType) {
      case 'conversational_assistant_bot':
        return 'CONVERSATIONAL';
      case 'configured_assistant_bot':
        return 'CONFIGURATION';
      case 'corporate_chat_assistant_bot':
        return 'CORPORATE';
      case 'setup_guide_assistant_bot':
        return 'SETUP GUIDE';
      default:
        return botType.toUpperCase();
    }
  }
}