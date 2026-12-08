import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_result.dart';
import '../../../domain/use_cases/get_chatbots_use_case.dart';
import 'chat_list_event.dart';
import 'chat_list_state.dart';

/// BLoC that loads the list of chat assistants for a given bot type.
class ChatListBloc extends Bloc<ChatListEvent, ChatListState> {
  ChatListBloc(this._getChatbotsUseCase) : super(const ChatListState()) {
    on<ChatListRequested>(_onRequested);
    on<ChatListRefreshed>(_onRequested);
  }

  final GetChatbotsUseCase _getChatbotsUseCase;

  Future<void> _onRequested(
    ChatListEvent event,
    Emitter<ChatListState> emit,
  ) async {
    final botType = switch (event) {
      ChatListRequested(:final botType) => botType,
      ChatListRefreshed(:final botType) => botType,
    };

    emit(
      state.copyWith(
        status: ChatListStatus.loading,
        botType: botType,
        errorMessage: null,
      ),
    );

    final result = await _getChatbotsUseCase(botType);

    switch (result) {
      case ApiSuccess(:final data):
        emit(
          state.copyWith(
            status: ChatListStatus.success,
            assistants: data,
            errorMessage: null,
          ),
        );
      case ApiFailureResult(:final error):
        emit(
          state.copyWith(
            status: ChatListStatus.failure,
            errorMessage: error.message,
          ),
        );
    }
  }
}
