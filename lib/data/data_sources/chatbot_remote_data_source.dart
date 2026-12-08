import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import '../../core/network/api_result.dart';
import '../../core/network/exceptions/app_exception.dart';
import '../models/base/base_response_model.dart';
import '../models/chatbot/chatbot_list_data_model.dart';
import '../models/chatbot/chatbot_session_model.dart';
import '../models/chatbot/token_status_model.dart';
import '../services/chatbot_service.dart';

/// Remote data source that delegates chatbot API calls to [ChatbotService].
///
/// All responses are mapped to [ApiResult] so that exceptions are handled in a
/// single, predictable way for the rest of the app, mirroring the pattern used
/// by [AuthRemoteDataSource].
class ChatbotRemoteDataSource {
  const ChatbotRemoteDataSource(this._chatbotService);

  final ChatbotService _chatbotService;

  /// Fetches the list of chatbots for the given [botType] query parameter.
  Future<ApiResult<ChatbotListDataModel>> getChatbots(String botType) async {
    return _fetchChatbots(() => _chatbotService.getChatbots(botType));
  }

  /// Fetches the full list of chatbots without filtering by bot type.
  Future<ApiResult<ChatbotListDataModel>> getAllChatbots() async {
    return _fetchChatbots(() => _chatbotService.getAllChatbots());
  }

  /// Fetches the chat sessions for the chatbot identified by [chatbotId].
  Future<ApiResult<List<ChatbotSessionModel>>> getChatbotSessions(
    String chatbotId,
  ) async {
    try {
      developer.log(
        'Fetching sessions for chatbot $chatbotId...',
        name: 'ChatbotRemoteDataSource',
      );
      final response = await _chatbotService.getChatbotSessions(chatbotId);

      if (response.success && response.data != null) {
        developer.log(
          'Sessions fetched successfully: ${response.data!.length} sessions',
          name: 'ChatbotRemoteDataSource',
        );
        return ApiSuccess(response.data!);
      }

      developer.log(
        'Failed to fetch sessions: ${response.error?.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return ApiFailureResult(
        ApiFailure(
          message: response.error?.message ?? 'Failed to load chat sessions.',
          type: response.error?.type,
          correlationId: response.error?.correlationId,
          statusCode: response.statusCode,
        ),
      );
    } on DioException catch (e) {
      developer.log(
        'DioException fetching sessions: ${e.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return _mapDioException(e);
    } on AppException catch (e) {
      developer.log(
        'AppException fetching sessions: ${e.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return _mapAppException(e);
    } catch (e) {
      developer.log(
        'Unexpected error fetching sessions: $e',
        name: 'ChatbotRemoteDataSource',
      );
      return const ApiFailureResult(
        ApiFailure(message: 'Something went wrong. Please try again.'),
      );
    }
  }

  /// Fetches the full message history for the session identified by
  /// [sessionId] under the chatbot identified by [chatbotId].
  ///
  /// The endpoint's outer `data` field is an envelope object
  /// (`{ "data": "<jwe>" }`), not a bare JWE string — see
  /// [ChatSessionMessagesEnvelopeModel]. This method unwraps that envelope
  /// and returns just the inner JWE compact serialization; the repository
  /// is responsible for decrypting it.
  Future<ApiResult<String>> getChatbotSessionMessages({
    required String chatbotId,
    required String sessionId,
  }) async {
    try {
      developer.log(
        'Fetching messages for chatbot $chatbotId, session $sessionId...',
        name: 'ChatbotRemoteDataSource',
      );
      final response = await _chatbotService.getChatbotSessionMessages(
        chatbotId,
        sessionId,
      );

      if (response.success && response.data != null) {
        developer.log(
          'Messages envelope fetched successfully',
          name: 'ChatbotRemoteDataSource',
        );
        return ApiSuccess(response.data!.data);
      }

      developer.log(
        'Failed to fetch messages: ${response.error?.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return ApiFailureResult(
        ApiFailure(
          message: response.error?.message ?? 'Failed to load chat history.',
          type: response.error?.type,
          correlationId: response.error?.correlationId,
          statusCode: response.statusCode,
        ),
      );
    } on DioException catch (e) {
      developer.log(
        'DioException fetching messages: ${e.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return _mapDioException(e);
    } on AppException catch (e) {
      developer.log(
        'AppException fetching messages: ${e.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return _mapAppException(e);
    } catch (e) {
      developer.log(
        'Unexpected error fetching messages: $e',
        name: 'ChatbotRemoteDataSource',
      );
      return const ApiFailureResult(
        ApiFailure(message: 'Something went wrong. Please try again.'),
      );
    }
  }

  /// Fetches the token-credit status for the chatbot identified by
  /// [chatbotId].
  ///
  /// The response's `data` field is **not** e2e-encrypted, so no decryption
  /// is needed — the model is returned as-is.
  Future<ApiResult<TokenStatusModel>> getChatbotTokenStatus(
    String chatbotId,
  ) async {
    try {
      developer.log(
        'Fetching token status for chatbot $chatbotId...',
        name: 'ChatbotRemoteDataSource',
      );
      final response = await _chatbotService.getChatbotTokenStatus(chatbotId);

      if (response.success && response.data != null) {
        developer.log(
          'Token status fetched successfully: exceeded=${response.data!.exceeded}',
          name: 'ChatbotRemoteDataSource',
        );
        return ApiSuccess(response.data!);
      }

      developer.log(
        'Failed to fetch token status: ${response.error?.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return ApiFailureResult(
        ApiFailure(
          message:
              response.error?.message ?? 'Failed to load token status.',
          type: response.error?.type,
          correlationId: response.error?.correlationId,
          statusCode: response.statusCode,
        ),
      );
    } on DioException catch (e) {
      developer.log(
        'DioException fetching token status: ${e.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return _mapDioException(e);
    } on AppException catch (e) {
      developer.log(
        'AppException fetching token status: ${e.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return _mapAppException(e);
    } catch (e) {
      developer.log(
        'Unexpected error fetching token status: $e',
        name: 'ChatbotRemoteDataSource',
      );
      return const ApiFailureResult(
        ApiFailure(message: 'Something went wrong. Please try again.'),
      );
    }
  }

  Future<ApiResult<ChatbotListDataModel>> _fetchChatbots(
    Future<BaseResponseModel<ChatbotListDataModel>> Function() fetch,
  ) async {
    try {
      developer.log(
        'Fetching chatbots...',
        name: 'ChatbotRemoteDataSource',
      );
      final response = await fetch();

      if (response.success && response.data != null) {
        developer.log(
          'Chatbots fetched successfully: ${response.data!.total} bots',
          name: 'ChatbotRemoteDataSource',
        );
        return ApiSuccess(response.data!);
      }

      developer.log(
        'Failed to fetch chatbots: ${response.error?.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return ApiFailureResult(
        ApiFailure(
          message: response.error?.message ?? 'Failed to load chatbots.',
          type: response.error?.type,
          correlationId: response.error?.correlationId,
          statusCode: response.statusCode,
        ),
      );
    } on DioException catch (e) {
      developer.log(
        'DioException fetching chatbots: ${e.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return _mapDioException(e);
    } on AppException catch (e) {
      developer.log(
        'AppException fetching chatbots: ${e.message}',
        name: 'ChatbotRemoteDataSource',
      );
      return _mapAppException(e);
    } catch (e) {
      developer.log(
        'Unexpected error fetching chatbots: $e',
        name: 'ChatbotRemoteDataSource',
      );
      return const ApiFailureResult(
        ApiFailure(message: 'Something went wrong. Please try again.'),
      );
    }
  }

  /// The [ErrorInterceptor] wraps every Dio error into an [AppException]
  /// and stores it in [DioException.error]. Retrofit throws a
  /// [DioException] for non-2xx responses, so we must unwrap the
  /// [AppException] here to preserve the backend's status code, type and
  /// message for the rest of the pipeline.
  ApiFailureResult<T> _mapDioException<T>(DioException e) {
    final appException = e.error;
    if (appException is AppException) {
      return ApiFailureResult(
        ApiFailure(
          message: appException.message,
          statusCode: appException.statusCode,
          type: appException is ServerException ? appException.errorType : null,
          correlationId:
              appException is ServerException ? appException.correlationId : null,
        ),
      );
    }

    return ApiFailureResult(
      ApiFailure(
        message: e.message ?? 'Something went wrong. Please try again.',
        statusCode: e.response?.statusCode,
      ),
    );
  }

  ApiFailureResult<T> _mapAppException<T>(AppException e) {
    return ApiFailureResult(
      ApiFailure(
        message: e.message,
        statusCode: e.statusCode,
        type: e is ServerException ? e.errorType : null,
        correlationId: e is ServerException ? e.correlationId : null,
      ),
    );
  }
}