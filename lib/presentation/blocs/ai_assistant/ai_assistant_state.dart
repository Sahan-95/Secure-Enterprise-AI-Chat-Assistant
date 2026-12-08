import 'package:equatable/equatable.dart';

import '../../../domain/entities/chat_message_entity.dart';

/// Sentinel used by [AiAssistantState.copyWith] to distinguish "field not
/// passed, keep current value" from "field explicitly passed as null".
class _Unset {
  const _Unset();
}

const Object _unset = _Unset();

/// Connection status of the AI assistant WebSocket tunnel.
enum AiAssistantConnectionStatus {
  /// No connection attempt has been made yet.
  initial,

  /// Currently opening the WebSocket and performing the auth handshake.
  connecting,

  /// Auth handshake succeeded; the tunnel is ready for messages.
  connected,

  /// The connection is closed or the handshake failed.
  disconnected,
}

/// State managed by [AiAssistantBloc].
class AiAssistantState extends Equatable {
  const AiAssistantState({
    this.connectionStatus = AiAssistantConnectionStatus.initial,
    this.messages = const [],
    this.botId,
    this.botName,
    this.sessionId,
    this.errorMessage,
    this.currentStreamingMessageId,
    this.isAwaitingResponse = false,
    this.tokenLimitExceeded = false,
    this.tokenLimitMessage,
    this.retryingTokenStatus = false,
  });

  /// Current status of the WebSocket connection.
  final AiAssistantConnectionStatus connectionStatus;

  /// Messages displayed in the chat UI (user + assistant).
  final List<ChatMessageEntity> messages;

  /// Backend identifier of the active corporate assistant.
  final String? botId;

  /// Display name of the active corporate assistant.
  final String? botName;

  /// Backend session identifier returned in the `done` WebSocket message.
  ///
  /// Sent back as `session_id` on subsequent messages so the backend can
  /// continue an existing conversation.
  final String? sessionId;

  /// Human-readable error shown when something goes wrong.
  final String? errorMessage;

  /// Id of the bot message currently being streamed into, or `null` when no
  /// response is in progress. Used to decide whether an incoming chunk
  /// should extend the last bubble or start a new one.
  final String? currentStreamingMessageId;

  /// True from the moment a message is sent until the *first* chunk of the
  /// bot's reply arrives (or the request fails). Drives the "typing" dots
  /// indicator — it covers exactly the latency gap where the user has sent
  /// a message but no content has streamed back yet.
  final bool isAwaitingResponse;

  /// True when the backend has returned a `token_limit_exceeded` error.
  ///
  /// While this is true the user cannot send any new messages and a
  /// persistent banner is shown above the input bar explaining the
  /// situation. The flag survives session switches because it is not
  /// cleared by [_onSessionSelected] or [_onNewChatStarted].
  final bool tokenLimitExceeded;

  /// Human-readable message returned by the backend alongside the
  /// `token_limit_exceeded` error code. Displayed inside the banner.
  final String? tokenLimitMessage;

  /// True while the token-status retry API call is in flight.
  ///
  /// Drives the loading indicator on the Retry button in the
  /// [TokenLimitBanner]. Prevents duplicate taps while the request is
  /// pending.
  final bool retryingTokenStatus;

  /// True when the WebSocket tunnel is fully established.
  bool get isConnected =>
      connectionStatus == AiAssistantConnectionStatus.connected;

  /// True while the bot is actively streaming a response (a bubble already
  /// exists and is growing).
  bool get isBotResponding => currentStreamingMessageId != null;

  AiAssistantState copyWith({
    AiAssistantConnectionStatus? connectionStatus,
    List<ChatMessageEntity>? messages,
    Object? botId = _unset,
    Object? botName = _unset,
    Object? sessionId = _unset,
    String? errorMessage,
    Object? currentStreamingMessageId = _unset,
    bool? isAwaitingResponse,
    bool? tokenLimitExceeded,
    Object? tokenLimitMessage = _unset,
    bool? retryingTokenStatus,
  }) {
    return AiAssistantState(
      connectionStatus: connectionStatus ?? this.connectionStatus,
      messages: messages ?? this.messages,
      botId: identical(botId, _unset) ? this.botId : botId as String?,
      botName: identical(botName, _unset) ? this.botName : botName as String?,
      sessionId:
          identical(sessionId, _unset) ? this.sessionId : sessionId as String?,
      // Preserves the original design intent: any state update clears a
      // stale error unless the caller explicitly passes a new one.
      errorMessage: errorMessage,
      currentStreamingMessageId: identical(currentStreamingMessageId, _unset)
          ? this.currentStreamingMessageId
          : currentStreamingMessageId as String?,
      isAwaitingResponse: isAwaitingResponse ?? this.isAwaitingResponse,
      tokenLimitExceeded: tokenLimitExceeded ?? this.tokenLimitExceeded,
      tokenLimitMessage: identical(tokenLimitMessage, _unset)
          ? this.tokenLimitMessage
          : tokenLimitMessage as String?,
      retryingTokenStatus: retryingTokenStatus ?? this.retryingTokenStatus,
    );
  }

  @override
  List<Object?> get props => [
        connectionStatus,
        messages,
        botId,
        botName,
        sessionId,
        errorMessage,
        currentStreamingMessageId,
        isAwaitingResponse,
        tokenLimitExceeded,
        tokenLimitMessage,
        retryingTokenStatus,
      ];
}