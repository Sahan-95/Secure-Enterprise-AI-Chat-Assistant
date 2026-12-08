import 'package:equatable/equatable.dart';

/// Events handled by [RecentChatsBloc].
sealed class RecentChatsEvent extends Equatable {
  const RecentChatsEvent();

  @override
  List<Object?> get props => [];
}

/// Emitted when the side drawer is opened and recent chats should be loaded.
class RecentChatsRequested extends RecentChatsEvent {
  const RecentChatsRequested();
}

/// Emitted when the user explicitly refreshes the recent chats list.
class RecentChatsRefreshed extends RecentChatsEvent {
  const RecentChatsRefreshed();
}
