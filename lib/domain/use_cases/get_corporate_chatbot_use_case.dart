import 'dart:developer' as developer;

import '../../core/network/api_result.dart';
import '../entities/chat_assistant_entity.dart';
import '../repositories/chatbot_repository.dart';

/// Use case that returns the corporate assistant from the `/chatbots`
/// endpoint.
///
/// The backend returns several bots, but the AI assistant screen only
/// communicates with the one whose [ChatAssistantEntity.botType] is
/// `corporate_chat_assistant_bot`.
class GetCorporateChatbotUseCase {
  const GetCorporateChatbotUseCase(this._repository);

  final ChatbotRepository _repository;

  /// The raw `bot_type` value returned by the backend for the corporate
  /// chat assistant.
  static const String corporateBotType = 'corporate_chat_assistant_bot';

  /// Fetches all chatbots and returns the corporate assistant, if present.
  Future<ApiResult<ChatAssistantEntity>> call() async {
    developer.log(
      'Fetching all chatbots to find corporate assistant...',
      name: 'GetCorporateChatbotUseCase',
    );
    final result = await _repository.getAllChatbots();

    return result.map(
      success: (value) {
        developer.log(
          'Got ${value.data.length} chatbots, filtering by botType=$corporateBotType',
          name: 'GetCorporateChatbotUseCase',
        );
        final corporateBot = value.data.cast<ChatAssistantEntity?>().firstWhere(
          (bot) => bot?.botType == corporateBotType,
          orElse: () => null,
        );

        if (corporateBot == null) {
          developer.log(
            'No chatbot found with botType=$corporateBotType',
            name: 'GetCorporateChatbotUseCase',
          );
          return const ApiFailureResult(
            ApiFailure(
              message: 'Corporate assistant not found.',
            ),
          );
        }

        developer.log(
          'Found corporate assistant: id=${corporateBot.id}, name=${corporateBot.name}',
          name: 'GetCorporateChatbotUseCase',
        );
        return ApiSuccess(corporateBot);
      },
      failure: (value) => ApiFailureResult(value.error),
    );
  }
}
