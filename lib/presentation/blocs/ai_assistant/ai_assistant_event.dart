import 'package:equatable/equatable.dart';

/// Events handled by [AiAssistantBloc].
sealed class AiAssistantEvent extends Equatable {
  const AiAssistantEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched when the AI assistant screen is first built.
///
/// Triggers reading the access token from secure storage and opening the
/// WebSocket connection.
class AiAssistantStarted extends AiAssistantEvent {
  const AiAssistantStarted();
}

/// Dispatched when the user taps "New Chat" from the side drawer.
///
/// Clears the current conversation and reconnects the WebSocket so the
/// backend starts a fresh assistant session.
class AiAssistantNewChatStarted extends AiAssistantEvent {
  const AiAssistantNewChatStarted();
}

/// Dispatched when the user sends a text message.
class AiAssistantMessageSent extends AiAssistantEvent {
  const AiAssistantMessageSent(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// Internal event emitted when the WebSocket connection status changes.
class AiAssistantConnectionStatusChanged extends AiAssistantEvent {
  const AiAssistantConnectionStatusChanged({
    required this.isConnected,
    this.errorMessage,
  });

  final bool isConnected;

  /// Optional error message when the connection fails.
  final String? errorMessage;

  @override
  List<Object?> get props => [isConnected, errorMessage];
}

/// Internal event emitted when the corporate assistant is loaded from the
/// `/chatbots` endpoint.
class AiAssistantBotLoaded extends AiAssistantEvent {
  const AiAssistantBotLoaded({required this.botId, required this.botName});

  final String botId;
  final String botName;

  @override
  List<Object?> get props => [botId, botName];
}

/// Internal event emitted when the corporate assistant could not be loaded
/// from the `/chatbots` endpoint.
///
/// This is deliberately **separate** from [AiAssistantConnectionStatusChanged]
/// so that a failed REST call to `/chatbots` does not flip the WebSocket
/// connection indicator to disconnected — the WebSocket tunnel and the
/// REST API are independent services and can be in different states.
class AiAssistantBotLoadFailed extends AiAssistantEvent {
  const AiAssistantBotLoadFailed(this.errorMessage);

  final String errorMessage;

  @override
  List<Object?> get props => [errorMessage];
}

/// Internal event emitted for each streamed `chunk` message from the
/// WebSocket.
///
/// Carries only the raw text delta — the reducer decides whether to append
/// it to the in-progress bot bubble or start a new one, using the
/// authoritative state at the time the event is processed (never a value
/// read outside the BLoC's serialized event queue).
class AiAssistantChunkReceived extends AiAssistantEvent {
  const AiAssistantChunkReceived(this.textDelta);

  final String textDelta;

  @override
  List<Object?> get props => [textDelta];
}

/// Internal event emitted when a `done` message is received, regardless of
/// whether it carries a session id. Marks the current bot response as
/// finished so the next chunk (from a future turn) starts a new bubble.
class AiAssistantResponseCompleted extends AiAssistantEvent {
  const AiAssistantResponseCompleted();
}

/// Dispatched when the user selects a recent chat session from the side
/// drawer. Loads the historical messages for that session and replaces the
/// current conversation.
class AiAssistantSessionSelected extends AiAssistantEvent {
  const AiAssistantSessionSelected(this.sessionId);

  final String sessionId;

  @override
  List<Object?> get props => [sessionId];
}

/// Internal event emitted when the backend returns a `session_id` in the
/// `done` message payload.
class AiAssistantSessionIdReceived extends AiAssistantEvent {
  const AiAssistantSessionIdReceived(this.sessionId);

  final String sessionId;

  @override
  List<Object?> get props => [sessionId];
}

/// Internal event dispatched when [TokenRefreshNotifier] signals that the
/// access token has been refreshed by [TokenRefreshInterceptor].
///
/// The BLoC reads the fresh access token from [AuthTokenStorage] and
/// re-authenticates the active WebSocket connection so subsequent
/// messages use the new token without requiring a full re-login.
class AiAssistantTokenRefreshed extends AiAssistantEvent {
  const AiAssistantTokenRefreshed();
}

/// Internal event dispatched when the WebSocket returns an `error` frame
/// whose `code` is `token_limit_exceeded`.
///
/// Sets [AiAssistantState.tokenLimitExceeded] to `true` so the UI shows a
/// persistent banner above the input bar and blocks all further chat
/// interactions (text and voice) until the issue is resolved.
class AiAssistantTokenLimitExceeded extends AiAssistantEvent {
  const AiAssistantTokenLimitExceeded(this.message);

  /// Human-readable message from the backend.
  final String message;

  @override
  List<Object?> get props => [message];
}

/// Dispatched when the user taps the Retry button in the
/// `token_limit_exceeded` banner.
///
/// Calls `GET /chatbots/{chatbot_id}/token-status` to check whether the
/// company's credits have been renewed. If the response's `exceeded` flag
/// is `false`, the banner is dismissed and chat is re-enabled. If it is
/// still `true`, the banner stays visible.
class AiAssistantRetryTokenStatusRequested extends AiAssistantEvent {
  const AiAssistantRetryTokenStatusRequested();
}
