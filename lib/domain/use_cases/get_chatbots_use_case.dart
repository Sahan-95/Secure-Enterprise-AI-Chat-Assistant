import '../../core/network/api_result.dart';
import '../../core/utils/enums/bot_type.dart';
import '../entities/chat_assistant_entity.dart';
import '../repositories/chatbot_repository.dart';

/// Use case that fetches the list of chat assistants for a given bot type.
class GetChatbotsUseCase {
  const GetChatbotsUseCase(this._repository);

  final ChatbotRepository _repository;

  Future<ApiResult<List<ChatAssistantEntity>>> call(BotType botType) {
    return _repository.getChatbots(botType);
  }
}
