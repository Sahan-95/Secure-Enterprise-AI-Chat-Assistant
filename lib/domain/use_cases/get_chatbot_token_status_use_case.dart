import 'dart:developer' as developer;

import '../../core/network/api_result.dart';
import '../entities/token_status_entity.dart';
import '../repositories/chatbot_repository.dart';

/// Use case that fetches the token-credit status for a chatbot.
///
/// Called by the AI assistant BLoC when the user taps the Retry button in
/// the `token_limit_exceeded` banner. The returned
/// [TokenStatusEntity.exceeded] flag decides whether the banner stays
/// visible (`true`) or is dismissed (`false`).
class GetChatbotTokenStatusUseCase {
  const GetChatbotTokenStatusUseCase(this._repository);

  final ChatbotRepository _repository;

  Future<ApiResult<TokenStatusEntity>> call(String chatbotId) async {
    developer.log(
      'Fetching token status for chatbot $chatbotId...',
      name: 'GetChatbotTokenStatusUseCase',
    );
    return _repository.getChatbotTokenStatus(chatbotId);
  }
}
