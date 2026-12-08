import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../../core/utils/constants/api_constants.dart';
import '../models/base/base_response_model.dart';
import '../models/chatbot/chat_session_messages_envelope_model.dart';
import '../models/chatbot/chatbot_list_data_model.dart';
import '../models/chatbot/chatbot_session_model.dart';
import '../models/chatbot/token_status_model.dart';

part 'chatbot_service.g.dart';

/// Retrofit service for chatbot-related endpoints.
///
/// The access token (Bearer) is attached automatically by the
/// [AuthInterceptor] configured on the shared [Dio] instance, so the service
/// methods only need to declare the endpoint contract.
@RestApi()
abstract class ChatbotService {
  factory ChatbotService(Dio dio, {String baseUrl}) = _ChatbotService;

  /// Fetches the list of chatbots filtered by [botType].
  ///
  /// [botType] is the raw `bot_type` query parameter value, e.g.
  /// `conversational_assistant_bot`.
  @GET(ApiConstants.chatbots)
  Future<BaseResponseModel<ChatbotListDataModel>> getChatbots(
    @Query('bot_type') String botType,
  );

  /// Fetches the full list of chatbots without filtering by bot type.
  ///
  /// Used by the AI assistant to locate the corporate assistant after the
  /// WebSocket connection is established.
  @GET(ApiConstants.chatbots)
  Future<BaseResponseModel<ChatbotListDataModel>> getAllChatbots();

  /// Fetches the chat sessions for the chatbot identified by [chatbotId].
  ///
  /// The response is decrypted automatically by the central
  /// [ResponseDecryptionInterceptor] before Retrofit deserializes it.
  @GET(ApiConstants.chatbotSessions)
  Future<BaseResponseModel<List<ChatbotSessionModel>>> getChatbotSessions(
    @Path('chatbot_id') String chatbotId,
  );

  /// Fetches the full message history for the session identified by
  /// [sessionId] under the chatbot identified by [chatbotId].
  ///
  /// The outer response body is decrypted automatically by the central
  /// [ResponseDecryptionInterceptor] if it carries a top-level
  /// `encrypted_payload` — this endpoint does not, so that interceptor is a
  /// no-op here. Instead, the outer `data` field is itself an *object*
  /// wrapping a single `data` string (see [ChatSessionMessagesEnvelopeModel]
  /// for the exact shape), and that inner string is a JWE compact
  /// serialization that must be decrypted separately with the e2e key
  /// before parsing.
  @GET(ApiConstants.chatbotSessionMessages)
  Future<BaseResponseModel<ChatSessionMessagesEnvelopeModel>>
      getChatbotSessionMessages(
    @Path('chatbot_id') String chatbotId,
    @Path('session_id') String sessionId,
  );

  /// Fetches the token-credit status for the chatbot identified by
  /// [chatbotId].
  ///
  /// Used by the AI assistant to decide whether the
  /// `token_limit_exceeded` banner should stay visible (when `exceeded`
  /// is `true`) or be dismissed (when `exceeded` is `false`) after the
  /// user taps the Retry button.
  @GET(ApiConstants.chatbotTokenStatus)
  Future<BaseResponseModel<TokenStatusModel>> getChatbotTokenStatus(
    @Path('chatbot_id') String chatbotId,
  );
}