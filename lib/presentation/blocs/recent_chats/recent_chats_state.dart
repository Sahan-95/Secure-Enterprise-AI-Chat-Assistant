import 'package:equatable/equatable.dart';

import '../../../domain/entities/chatbot_session_entity.dart';

/// Status of the recent chats load operation.
enum RecentChatsStatus { initial, loading, success, failure }

/// State managed by [RecentChatsBloc].
class RecentChatsState extends Equatable {
  const RecentChatsState({
    this.status = RecentChatsStatus.initial,
    this.sessions = const [],
    this.errorMessage,
  });

  /// Current loading status of the recent chats list.
  final RecentChatsStatus status;

  /// The chat sessions displayed in the drawer.
  final List<ChatbotSessionEntity> sessions;

  /// Human-readable error message shown when [status] is
  /// [RecentChatsStatus.failure].
  final String? errorMessage;

  RecentChatsState copyWith({
    RecentChatsStatus? status,
    List<ChatbotSessionEntity>? sessions,
    String? errorMessage,
  }) {
    return RecentChatsState(
      status: status ?? this.status,
      sessions: sessions ?? this.sessions,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, sessions, errorMessage];
}
