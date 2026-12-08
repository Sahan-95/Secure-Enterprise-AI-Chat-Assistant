import 'package:equatable/equatable.dart';

import '../../../core/utils/enums/bot_type.dart';

sealed class ChatListEvent extends Equatable {
  const ChatListEvent();

  @override
  List<Object?> get props => [];
}

/// Emitted when the chat list screen is first loaded for the given [botType].
class ChatListRequested extends ChatListEvent {
  const ChatListRequested(this.botType);

  final BotType botType;

  @override
  List<Object?> get props => [botType];
}

/// Emitted when the user taps the retry button after a failure.
class ChatListRefreshed extends ChatListEvent {
  const ChatListRefreshed(this.botType);

  final BotType botType;

  @override
  List<Object?> get props => [botType];
}
