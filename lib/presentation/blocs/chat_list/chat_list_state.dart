import 'package:equatable/equatable.dart';

import '../../../core/utils/enums/bot_type.dart';
import '../../../domain/entities/chat_assistant_entity.dart';

/// Status of the chat list load operation.
enum ChatListStatus { initial, loading, success, failure }

class ChatListState extends Equatable {
  const ChatListState({
    this.status = ChatListStatus.initial,
    this.botType,
    this.assistants = const [],
    this.errorMessage,
  });

  /// Current loading status of the chat list.
  final ChatListStatus status;

  /// The bot type currently being loaded / loaded. Used by the retry button
  /// to re-dispatch without needing the original [serviceId].
  final BotType? botType;

  /// The assistants returned by the API.
  final List<ChatAssistantEntity> assistants;

  /// Human-readable error message shown when [status] is [ChatListStatus.failure].
  final String? errorMessage;

  ChatListState copyWith({
    ChatListStatus? status,
    BotType? botType,
    List<ChatAssistantEntity>? assistants,
    String? errorMessage,
  }) {
    return ChatListState(
      status: status ?? this.status,
      botType: botType ?? this.botType,
      assistants: assistants ?? this.assistants,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, botType, assistants, errorMessage];
}
