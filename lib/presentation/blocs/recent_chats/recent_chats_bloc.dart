import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_result.dart';
import '../../../core/storage/chatbot_storage.dart';
import '../../../domain/use_cases/get_chatbot_sessions_use_case.dart';
import 'recent_chats_event.dart';
import 'recent_chats_state.dart';

/// BLoC that loads the authenticated user's recent chatbot sessions for
/// display in the side drawer.
class RecentChatsBloc extends Bloc<RecentChatsEvent, RecentChatsState> {
  RecentChatsBloc(
    this._getChatbotSessionsUseCase,
    this._chatbotStorage,
  ) : super(const RecentChatsState()) {
    on<RecentChatsRequested>(_onRequested);
    on<RecentChatsRefreshed>(_onRequested);
  }

  final GetChatbotSessionsUseCase _getChatbotSessionsUseCase;
  final ChatbotStorage _chatbotStorage;

  Future<void> _onRequested(
    RecentChatsEvent event,
    Emitter<RecentChatsState> emit,
  ) async {
    final hasCachedData = state.sessions.isNotEmpty;

    emit(
      state.copyWith(
        status: RecentChatsStatus.loading,
        errorMessage: null,
      ),
    );

    final cachedSessions = await _chatbotStorage.readRecentSessions();
    if (cachedSessions.isNotEmpty && !hasCachedData) {
      emit(
        state.copyWith(
          status: RecentChatsStatus.success,
          sessions: cachedSessions,
          errorMessage: null,
        ),
      );
    }

    final result = await _getChatbotSessionsUseCase(
      chatbotStorage: _chatbotStorage,
    );

    switch (result) {
      case ApiSuccess(:final data):
        await _chatbotStorage.saveRecentSessions(data);
        emit(
          state.copyWith(
            status: RecentChatsStatus.success,
            sessions: data,
            errorMessage: null,
          ),
        );
      case ApiFailureResult(:final error):
        if (state.sessions.isEmpty) {
          emit(
            state.copyWith(
              status: RecentChatsStatus.failure,
              errorMessage: error.message,
            ),
          );
        } else {
          // Keep showing the existing sessions and just clear the loading
          // state so the drawer does not flash on refresh failure.
          emit(
            state.copyWith(
              status: RecentChatsStatus.success,
              errorMessage: error.message,
            ),
          );
        }
    }
  }
}
