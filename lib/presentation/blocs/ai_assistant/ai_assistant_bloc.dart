import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_result.dart';
import '../../../core/network/services/token_refresh_service.dart';
import '../../../core/network/websocket/chat_web_socket_client.dart';
import '../../../core/security/e2e_decryption_service.dart';
import '../../../core/storage/auth_token_storage.dart';
import '../../../core/storage/chatbot_storage.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../domain/entities/chat_message_entity.dart';
import '../../../domain/use_cases/get_chatbot_session_messages_use_case.dart';
import '../../../domain/use_cases/get_chatbot_token_status_use_case.dart';
import '../../../domain/use_cases/get_corporate_chatbot_use_case.dart';
import 'ai_assistant_event.dart';
import 'ai_assistant_state.dart';

/// BLoC that manages the AI assistant chat screen.
///
/// It owns the lifecycle of the [ChatWebSocketClient]:
/// - Connects when the screen is first shown.
/// - Loads the corporate assistant ID from `/chatbots` after the WebSocket
///   auth handshake succeeds.
/// - Reconnects when the user starts a new chat.
/// - Adds user messages to the UI immediately and forwards them to the
///   WebSocket once connected.
/// - Streams incoming `chunk` messages into a single growing bot bubble,
///   and stores the `session_id` from the `done` message so the next turn
///   continues the same backend conversation.
/// - Tracks [AiAssistantState.isAwaitingResponse] so the UI can show a
///   "typing" indicator for the latency window between sending a message
///   and the first chunk of the reply arriving.
/// - Lets the user browse a historical session (loaded via REST) without
///   tearing down the live WebSocket connection, since `session_id` is
///   carried per-message rather than per-connection. See [_generation] for
///   how stray frames from a request made *before* switching context are
///   discarded instead of corrupting the newly-displayed conversation.
///
/// **End-to-end encryption:** after login, the backend encrypts the `text`
/// field of `chunk` messages and the `data` field of `done` messages as JWE
/// compact serializations (`dir` + `A256GCM`), the same scheme used for REST
/// responses (see `ResponseDecryptionInterceptor`). Both fields must be
/// decrypted with [E2eDecryptionService] using the stored e2e key *before*
/// they can be parsed as JSON.
class AiAssistantBloc extends Bloc<AiAssistantEvent, AiAssistantState> {
  AiAssistantBloc(
    this._tokenStorage,
    this._getCorporateChatbotUseCase,
    this._e2eDecryptionService,
    this._chatbotStorage,
    this._getSessionMessagesUseCase,
    this._tokenRefreshNotifier,
    this._getChatbotTokenStatusUseCase,
  ) : super(const AiAssistantState()) {
    on<AiAssistantStarted>(_onStarted);
    on<AiAssistantNewChatStarted>(_onNewChatStarted);
    on<AiAssistantMessageSent>(_onMessageSent);
    on<AiAssistantConnectionStatusChanged>(_onConnectionStatusChanged);
    on<AiAssistantBotLoaded>(_onBotLoaded);
    on<AiAssistantBotLoadFailed>(_onBotLoadFailed);
    on<AiAssistantChunkReceived>(_onChunkReceived);
    on<AiAssistantResponseCompleted>(_onResponseCompleted);
    on<AiAssistantSessionIdReceived>(_onSessionIdReceived);
    on<AiAssistantSessionSelected>(_onSessionSelected);
    on<AiAssistantTokenRefreshed>(_onTokenRefreshed);
    on<AiAssistantTokenLimitExceeded>(_onTokenLimitExceeded);
    on<AiAssistantRetryTokenStatusRequested>(_onRetryTokenStatusRequested);

    // Subscribe to token refresh events so the WebSocket can be
    // re-authenticated with the new access token without a full teardown.
    _refreshSubscription = _tokenRefreshNotifier.onTokenRefreshed.listen((_) {
      add(AiAssistantTokenRefreshed());
    });
  }

  final AuthTokenStorage _tokenStorage;
  final GetCorporateChatbotUseCase _getCorporateChatbotUseCase;
  final E2eDecryptionService _e2eDecryptionService;
  final ChatbotStorage _chatbotStorage;
  final GetChatbotSessionMessagesUseCase _getSessionMessagesUseCase;
  final TokenRefreshNotifier _tokenRefreshNotifier;
  final GetChatbotTokenStatusUseCase _getChatbotTokenStatusUseCase;

  ChatWebSocketClient? _webSocketClient;
  StreamSubscription<ChatWebSocketStatus>? _statusSubscription;
  StreamSubscription<Map<String, dynamic>>? _messageSubscription;
  StreamSubscription<void>? _refreshSubscription;

  /// The e2e key used to decrypt `chunk`/`done` payloads, cached for the
  /// lifetime of the current WebSocket connection.
  String? _e2eKey;

  /// The e2e key that was active *before* the most recent rotation, retained
  /// as a decryption fallback.
  ///
  /// A token refresh can rotate the e2e key in storage and update [_e2eKey]
  /// to the new key, but the backend may keep encrypting `chunk`/`done`
  /// frames on the **existing** WebSocket connection with the old key (the
  /// `reauth` frame only re-authenticates the access token; it does not
  /// re-establish the e2e key context). When that happens both the cache
  /// and storage hold the new key, so the storage fallback in
  /// [_decryptField] would silently give up. Keeping the previous key here
  /// lets those transition-window frames be decrypted instead of dropped.
  String? _previousE2eKey;

  /// Sequential chain used to process incoming WebSocket messages one at a
  /// time, in arrival order.
  ///
  /// Decryption is asynchronous, so without this chain two chunks could
  /// have their decrypt calls resolve out of order and corrupt the streamed
  /// bot response (e.g. chunk 2's text landing before chunk 1's). Each
  /// message's processing is appended to this chain, guaranteeing it only
  /// starts after the previous message has been fully handled.
  Future<void> _messageProcessingChain = Future<void>.value();

  /// Bumped every time the visible conversation context changes wholesale —
  /// a new chat is started, or a historical session is loaded.
  ///
  /// The WebSocket connection stays alive across these switches (its
  /// `session_id` is per-message, not per-connection), so a response that
  /// was still streaming *before* the switch can keep arriving *after* it.
  /// Each incoming frame is tagged with the generation active when it was
  /// received; if that no longer matches [_generation] by the time it's
  /// decrypted and ready to apply, it's stale and is discarded instead of
  /// being appended onto whatever conversation is now on screen.
  int _generation = 0;

  @override
  Future<void> close() async {
    await _refreshSubscription?.cancel();
    _refreshSubscription = null;
    await _disposeWebSocket();
    return super.close();
  }

  Future<void> _onStarted(
    AiAssistantStarted event,
    Emitter<AiAssistantState> emit,
  ) async {
    emit(
      state.copyWith(connectionStatus: AiAssistantConnectionStatus.connecting),
    );
    // Call `GET /chatbots` FIRST, before the WebSocket handshake. This
    // guarantees the access token is fresh (the AuthInterceptor will
    // proactively refresh it via /auth/refresh if `expires_at` has passed
    // during this call) before the WebSocket reads it from storage for the
    // auth handshake. It also resolves the corporate assistant id, which
    // is required before the user can send any chat message.
    await _loadCorporateBot();
    // After the bot is loaded, check whether the token limit was exceeded
    // in a previous session. If the persisted flag is `true`, call the
    // token-status API to see if credits were restored — and only then
    // proceed with the WebSocket handshake. If the flag is `false`/absent,
    // skip the API call entirely (the WebSocket will notify us if the
    // limit is hit during chat).
    await _checkTokenStatusIfNeeded(emit);
    await _connect(emit);
  }

  Future<void> _onNewChatStarted(
    AiAssistantNewChatStarted event,
    Emitter<AiAssistantState> emit,
  ) async {
    _generation++;

    emit(
      state.copyWith(
        connectionStatus: AiAssistantConnectionStatus.connecting,
        messages: const [],
        sessionId: null,
        currentStreamingMessageId: null,
        errorMessage: null,
        isAwaitingResponse: false,
      ),
    );
    await _disposeWebSocket();
    // Re-load the corporate assistant before reconnecting the WebSocket so
    // the bot id is current and the access token is refreshed (if expired)
    // before the WebSocket auth handshake. See [_onStarted] for the full
    // rationale on why /chatbots must run before the WebSocket.
    await _loadCorporateBot();
    // Re-check the token status before connecting, in case the credits were
    // still exhausted when the user left the app (or hit the limit in the
    // previous conversation). Same flag-persistence mechanism as
    // [_onStarted].
    await _checkTokenStatusIfNeeded(emit);
    await _connect(emit);
  }

  Future<void> _onMessageSent(
    AiAssistantMessageSent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final trimmed = event.text.trim();
    if (trimmed.isEmpty) return;

    if (state.tokenLimitExceeded) return;

    final userMessage = ChatMessageEntity(
      id: 'user_${DateTime.now().microsecondsSinceEpoch}',
      text: trimmed,
      isFromUser: true,
      timestamp: DateTime.now(),
    );

    emit(state.copyWith(messages: [...state.messages, userMessage]));

    final botId = state.botId;
    if (botId == null || botId.isEmpty) {
      emit(
        state.copyWith(
          errorMessage:
              'The assistant is still loading. Please try again in a moment.',
        ),
      );
      return;
    }

    if (!state.isConnected) {
      emit(
        state.copyWith(
          errorMessage: 'Not connected. Please wait for reconnection.',
        ),
      );
      return;
    }

    final payload = <String, dynamic>{
      'type': 'chat',
      'chatbot_id': botId,
      'message': trimmed,
    };

    final sessionId = state.sessionId;
    if (sessionId != null && sessionId.isNotEmpty) {
      payload['session_id'] = sessionId;
    }

    _webSocketClient?.send(payload);

    // From here until the first chunk arrives (or the response errors out),
    // show the typing indicator in place of a bot bubble.
    emit(state.copyWith(isAwaitingResponse: true));
  }

  void _onConnectionStatusChanged(
    AiAssistantConnectionStatusChanged event,
    Emitter<AiAssistantState> emit,
  ) {
    final status = event.isConnected
        ? AiAssistantConnectionStatus.connected
        : AiAssistantConnectionStatus.disconnected;

    emit(
      state.copyWith(
        connectionStatus: status,
        errorMessage: event.isConnected ? null : event.errorMessage,
        // A dropped connection means no reply is coming for the pending
        // request either, so stop showing the typing indicator.
        isAwaitingResponse: event.isConnected
            ? state.isAwaitingResponse
            : false,
      ),
    );
  }

  void _onBotLoaded(
    AiAssistantBotLoaded event,
    Emitter<AiAssistantState> emit,
  ) {
    emit(state.copyWith(botId: event.botId, botName: event.botName));
  }

  /// Handles a failed `/chatbots` fetch.
  ///
  /// Records the error message on the state **without** touching the
  /// WebSocket connection status. The REST `/chatbots` endpoint and the
  /// WebSocket tunnel are independent services: a 401 from the chat REST
  /// API (e.g. while the freshly refreshed access token is still
  /// propagating to the chat backend) must not flip the "Live Chat" pill
  /// to disconnected when the WebSocket is in fact connected.
  void _onBotLoadFailed(
    AiAssistantBotLoadFailed event,
    Emitter<AiAssistantState> emit,
  ) {
    emit(state.copyWith(errorMessage: event.errorMessage));
  }

  /// Appends [event.textDelta] to the in-progress bot bubble, or starts a
  /// new one if no response is currently streaming.
  ///
  /// This is the only place that mutates `messages` for bot text, and it
  /// only ever runs inside the BLoC's serialized event loop — so concurrent
  /// chunks can never race on a stale read of `state.messages`.
  void _onChunkReceived(
    AiAssistantChunkReceived event,
    Emitter<AiAssistantState> emit,
  ) {
    if (event.textDelta.isEmpty) return;

    final streamingId = state.currentStreamingMessageId;
    final messages = state.messages;

    if (streamingId != null &&
        messages.isNotEmpty &&
        messages.last.id == streamingId) {
      final last = messages.last;
      final updated = last.copyWith(text: last.text + event.textDelta);
      emit(
        state.copyWith(
          messages: [...messages.sublist(0, messages.length - 1), updated],
        ),
      );
      return;
    }

    final newMessage = ChatMessageEntity(
      id: 'bot_${DateTime.now().microsecondsSinceEpoch}',
      text: event.textDelta,
      isFromUser: false,
      timestamp: DateTime.now(),
    );

    emit(
      state.copyWith(
        messages: [...messages, newMessage],
        currentStreamingMessageId: newMessage.id,
        // The first chunk has arrived, so the streamed bubble replaces the
        // typing indicator from here on.
        isAwaitingResponse: false,
      ),
    );
  }

  void _onResponseCompleted(
    AiAssistantResponseCompleted event,
    Emitter<AiAssistantState> emit,
  ) {
    emit(
      state.copyWith(
        currentStreamingMessageId: null,
        // Safety net: if a `done` frame arrives without any prior chunk
        // (e.g. an empty reply), still clear the typing indicator.
        isAwaitingResponse: false,
      ),
    );
  }

  void _onSessionIdReceived(
    AiAssistantSessionIdReceived event,
    Emitter<AiAssistantState> emit,
  ) {
    emit(state.copyWith(sessionId: event.sessionId));
  }

  Future<void> _onSessionSelected(
    AiAssistantSessionSelected event,
    Emitter<AiAssistantState> emit,
  ) async {
    // Invalidate any response that was still streaming from before this
    // switch — see [_generation] doc comment. Deliberately does NOT touch
    // the WebSocket connection: `session_id` travels per-message, not
    // per-connection, so there's no need to disconnect just to browse a
    // past conversation. Tearing the socket down here was also why the
    // "Chatting with ..." pill incorrectly flipped to disconnected every
    // time a recent chat was opened.
    _generation++;

    emit(
      state.copyWith(
        isAwaitingResponse: false,
        currentStreamingMessageId: null,
        errorMessage: null,
      ),
    );

    developer.log(
      'Loading historical messages for session ${event.sessionId}',
      name: 'AiAssistantBloc',
    );

    final result = await _getSessionMessagesUseCase(sessionId: event.sessionId);

    switch (result) {
      case ApiSuccess(:final data):
        developer.log(
          'Loaded ${data.length} historical messages for session '
          '${event.sessionId}',
          name: 'AiAssistantBloc',
        );
        emit(
          state.copyWith(
            messages: data,
            sessionId: event.sessionId,
            errorMessage: null,
          ),
        );
      case ApiFailureResult(:final error):
        developer.log(
          'Failed to load historical messages for session '
          '${event.sessionId}: ${error.message}',
          name: 'AiAssistantBloc',
        );
        emit(state.copyWith(errorMessage: error.message));
    }
  }

  Future<void> _loadCorporateBot() async {
    final result = await _getCorporateChatbotUseCase();

    result.map(
      success: (value) async {
        final bot = value.data;
        developer.log(
          'Corporate assistant loaded: id=${bot.id}, name=${bot.name}',
          name: 'AiAssistantBloc',
        );
        await _chatbotStorage.saveCorporateChatbotId(bot.id);
        add(AiAssistantBotLoaded(botId: bot.id, botName: bot.name));
      },
      failure: (value) {
        developer.log(
          'Failed to load corporate assistant: ${value.error.message}',
          name: 'AiAssistantBloc',
        );
        // Do NOT flip the WebSocket connection status here — the REST
        // `/chatbots` endpoint and the WebSocket tunnel are independent
        // services. A 401 from the chat REST API (e.g. while the freshly
        // refreshed access token is still propagating to the chat backend)
        // must not mark the "Live Chat" pill as disconnected when the
        // WebSocket is in fact connected. Surface the error separately so
        // the UI can show it without implying the tunnel is down.
        add(AiAssistantBotLoadFailed(value.error.message));
      },
    );
  }

  /// Handles token refresh notifications from [TokenRefreshInterceptor].
  ///
  /// Reads the fresh access token from [AuthTokenStorage] and calls
  /// [ChatWebSocketClient.reauth] on the active WebSocket so subsequent
  /// messages are authenticated with the new token. Also refreshes the
  /// cached e2e key in case the backend rotated it.
  Future<void> _onTokenRefreshed(
    AiAssistantTokenRefreshed event,
    Emitter<AiAssistantState> emit,
  ) async {
    final client = _webSocketClient;
    if (client == null) return; // No active connection — nothing to re-auth.

    final newToken = await _tokenStorage.readAccessToken();
    if (newToken == null || newToken.isEmpty) return;

    // Refresh the cached e2e key in case the backend rotated it. Retain the
    // previous key as a fallback — the existing WebSocket connection may
    // still receive frames encrypted with it (see [_previousE2eKey]).
    final refreshedE2eKey = await _tokenStorage.readE2eKey();
    if (refreshedE2eKey != null &&
        refreshedE2eKey.isNotEmpty &&
        refreshedE2eKey != _e2eKey) {
      _previousE2eKey = _e2eKey;
      _e2eKey = refreshedE2eKey;
      developer.log(
        'E2E key rotated during token refresh; previous key retained as '
        'fallback for in-flight WebSocket frames.',
        name: 'AiAssistantBloc',
      );
    }

    developer.log(
      'Token refreshed — re-authenticating WebSocket',
      name: 'AiAssistantBloc',
    );

    await client.reauth(newToken);
  }

  /// Handles the `token_limit_exceeded` error from the WebSocket.
  ///
  /// Sets the [AiAssistantState.tokenLimitExceeded] flag so the UI shows
  /// a persistent banner above the input bar and blocks all further chat
  /// interactions. Clears any in-progress streaming state since no more
  /// chunks will arrive.
  void _onTokenLimitExceeded(
    AiAssistantTokenLimitExceeded event,
    Emitter<AiAssistantState> emit,
  ) {
    developer.log(
      'Token limit exceeded — blocking further chat interactions: '
      '${event.message}',
      name: 'AiAssistantBloc',
    );

    emit(
      state.copyWith(
        tokenLimitExceeded: true,
        tokenLimitMessage: event.message,
        isAwaitingResponse: false,
        currentStreamingMessageId: null,
      ),
    );

    // Persist the flag so the next app launch can re-check the token
    // status and show the banner without waiting for a WebSocket error.
    // Fire-and-forget — the storage write will complete independently.
    _chatbotStorage.saveTokenLimitExceeded(true);
  }

  /// Handles the Retry button tap in the `token_limit_exceeded` banner.
  ///
  /// Calls `GET /chatbots/{chatbot_id}/token-status` to check whether the
  /// company's credits have been renewed. While the request is in flight,
  /// [AiAssistantState.retryingTokenStatus] is `true` so the UI can show a
  /// loading indicator on the Retry button and prevent duplicate taps.
  ///
  /// - If the response's `exceeded` flag is `false`, the banner is
  ///   dismissed (`tokenLimitExceeded` → `false`, `tokenLimitMessage` →
  ///   `null`) and the user can resume chatting.
  /// - If `exceeded` is still `true`, the banner stays visible. The
  ///   [tokenLimitMessage] is kept as-is so the existing copy remains.
  Future<void> _onRetryTokenStatusRequested(
    AiAssistantRetryTokenStatusRequested event,
    Emitter<AiAssistantState> emit,
  ) async {
    final botId = state.botId;
    if (botId == null || botId.isEmpty) {
      developer.log(
        'Retry requested but no botId available — ignoring.',
        name: 'AiAssistantBloc',
      );
      return;
    }

    emit(state.copyWith(retryingTokenStatus: true));

    developer.log(
      'Checking token status for chatbot $botId...',
      name: 'AiAssistantBloc',
    );

    final result = await _getChatbotTokenStatusUseCase(botId);

    switch (result) {
      case ApiSuccess(:final data):
        developer.log(
          'Token status received: exceeded=${data.exceeded}',
          name: 'AiAssistantBloc',
        );
        if (data.exceeded) {
          // Still exceeded — keep the banner, just clear the loading flag.
          emit(state.copyWith(retryingTokenStatus: false));
        } else {
          // Credits renewed — dismiss the banner and re-enable chat.
          // Clear the persisted flag so the next app open skips the
          // token-status API call.
          await _chatbotStorage.clearTokenLimitExceeded();
          emit(
            state.copyWith(
              tokenLimitExceeded: false,
              tokenLimitMessage: null,
              retryingTokenStatus: false,
            ),
          );
        }
      case ApiFailureResult(:final error):
        developer.log(
          'Token status check failed: ${error.message}',
          name: 'AiAssistantBloc',
        );
        emit(
          state.copyWith(
            retryingTokenStatus: false,
            errorMessage: error.message,
          ),
        );
    }
  }

  /// Checks the persisted `token_limit_exceeded` flag and, if `true`, calls
  /// the token-status API to see whether the company's credits were
  /// restored since the last session.
  ///
  /// Called from [_onStarted] and [_onNewChatStarted] after
  /// [_loadCorporateBot] (so [AiAssistantState.botId] is available) and
  /// before [_connect] (so the banner is shown before the user can type).
  ///
  /// - If the persisted flag is `false`/absent, this is a **no-op**: the
  ///   credits are not exceeded, so no API call is needed. The WebSocket
  ///   will notify us via a `token_limit_exceeded` error if the limit is
  ///   hit during the upcoming chat.
  /// - If the persisted flag is `true`, calls
  ///   `GET /chatbots/{chatbot_id}/token-status`:
  ///   - `exceeded == false` → credits restored → clear the persisted flag
  ///     and dismiss the banner (if any).
  ///   - `exceeded == true` → still exhausted → show the banner and keep
  ///     the persisted flag so the next launch re-checks too.
  Future<void> _checkTokenStatusIfNeeded(Emitter<AiAssistantState> emit) async {
    final wasExceeded = await _chatbotStorage.readTokenLimitExceeded();
    if (!wasExceeded) {
      developer.log(
        'No persisted token-limit-exceeded flag — skipping token-status '
        'check.',
        name: 'AiAssistantBloc',
      );
      return;
    }

    final botId = state.botId;
    if (botId == null || botId.isEmpty) {
      developer.log(
        'Persisted token-limit-exceeded flag is set but no botId is '
        'available — keeping banner from previous state.',
        name: 'AiAssistantBloc',
      );
      return;
    }

    developer.log(
      'Persisted token-limit-exceeded flag found — checking token status '
      'for chatbot $botId...',
      name: 'AiAssistantBloc',
    );

    final result = await _getChatbotTokenStatusUseCase(botId);

    switch (result) {
      case ApiSuccess(:final data):
        developer.log(
          'Token status on launch: exceeded=${data.exceeded}',
          name: 'AiAssistantBloc',
        );
        if (data.exceeded) {
          // Still exceeded — show the banner and keep the persisted flag.
          emit(
            state.copyWith(
              tokenLimitExceeded: true,
              tokenLimitMessage: state.tokenLimitMessage ??
                  AppStrings.tokenLimitExceededMessage,
            ),
          );
        } else {
          // Credits restored — clear the persisted flag and dismiss the
          // banner so the user can chat immediately.
          await _chatbotStorage.clearTokenLimitExceeded();
          emit(
            state.copyWith(
              tokenLimitExceeded: false,
              tokenLimitMessage: null,
            ),
          );
        }
      case ApiFailureResult(:final error):
        developer.log(
          'Token status check on launch failed: ${error.message} — '
          'keeping the banner as a precaution.',
          name: 'AiAssistantBloc',
        );
        // On failure, assume the worst and show the banner so the user
        // is not surprised by a silent block when they try to send.
        emit(
          state.copyWith(
            tokenLimitExceeded: true,
            tokenLimitMessage: state.tokenLimitMessage ??
                AppStrings.tokenLimitExceededMessage,
          ),
        );
    }
  }

  Future<void> _connect(Emitter<AiAssistantState> emit) async {
    final token = await _tokenStorage.readAccessToken();

    if (token == null || token.isEmpty) {
      emit(
        state.copyWith(
          connectionStatus: AiAssistantConnectionStatus.disconnected,
          errorMessage: 'Authentication token not found. Please log in again.',
        ),
      );
      return;
    }

    // Cache the e2e key for this connection's lifetime so we don't hit
    // secure storage on every single chunk. Retain the previous key (if any)
    // as a fallback for frames encrypted before the rotation.
    final storedKey = await _tokenStorage.readE2eKey();
    if (storedKey != null && storedKey.isNotEmpty && storedKey != _e2eKey) {
      _previousE2eKey = _e2eKey;
      _e2eKey = storedKey;
    } else if (storedKey != null && storedKey.isNotEmpty) {
      _e2eKey = storedKey;
    }
    if (_e2eKey == null || _e2eKey!.isEmpty) {
      developer.log(
        'No e2e key found. WebSocket chunk/done payloads will not be '
        'decryptable until the user logs in again.',
        name: 'AiAssistantBloc',
      );
    }

    // Reset the processing chain so messages from a previous connection
    // (if any) can't leak into this one's ordering.
    _messageProcessingChain = Future<void>.value();

    final client = ChatWebSocketClient(accessToken: token);
    _webSocketClient = client;

    _statusSubscription = client.statusStream.listen((status) {
      add(
        AiAssistantConnectionStatusChanged(
          isConnected: status == ChatWebSocketStatus.connected,
        ),
      );
    });

    _messageSubscription = client.messageStream.listen(_handleWebSocketMessage);

    await client.connect();
  }

  /// Translates raw WebSocket payloads into BLoC events.
  ///
  /// Each message is appended to [_messageProcessingChain] rather than
  /// handled immediately, so that the async decryption work for chunk N
  /// always completes and dispatches its event before chunk N+1 starts —
  /// preserving the order text is appended to the bot's bubble. The
  /// [_generation] active at the moment the raw frame arrives is captured
  /// here and threaded through, so a frame that belongs to a conversation
  /// the user has since navigated away from can be dropped instead of
  /// corrupting whatever is now on screen.
  void _handleWebSocketMessage(Map<String, dynamic> payload) {
    final type = payload['type'] as String?;
    final requestGeneration = _generation;

    switch (type) {
      case 'chunk':
        _messageProcessingChain = _messageProcessingChain.then(
          (_) => _forwardChunk(payload, requestGeneration),
        );
      case 'done':
        _messageProcessingChain = _messageProcessingChain.then(
          (_) => _forwardDone(payload, requestGeneration),
        );
      case 'error':
        _handleErrorPayload(payload);
      default:
        break;
    }
  }

  /// Handles `error`-type WebSocket payloads.
  ///
  /// Currently recognises the `token_limit_exceeded` error code and
  /// dispatches [AiAssistantTokenLimitExceeded] so the UI can show a
  /// persistent banner and block further chat interactions.
  void _handleErrorPayload(Map<String, dynamic> payload) {
    final code = payload['code'] as String?;

    // The backend may send `message` as either a plain `String` or a
    // localization map keyed by language code
    // (`{"en": "...", "es": "...", "ca": "..."}`). Extract a plain message
    // from either shape so a type cast here can never throw and break the
    // message stream subscription (which was freezing the app).
    final rawMessage = payload['message'];
    final message = _extractLocalizedMessage(rawMessage);

    developer.log(
      'WebSocket error received: code=$code, message=$message',
      name: 'AiAssistantBloc',
    );

    if (code == 'token_limit_exceeded') {
      add(AiAssistantTokenLimitExceeded(message));
    }
  }

  /// Extracts a plain message string from the WebSocket error `message`
  /// field, which may be either a plain `String` or a localization map.
  ///
  /// - When [raw] is a `String`, it is returned as-is.
  /// - When [raw] is a `Map`, the `en` entry is preferred, falling back to
  ///   the first available value, and finally to the canonical
  ///   [AppStrings.tokenLimitExceededMessage] when no entry is present.
  /// - When [raw] is `null` or any other type, the canonical message is
  ///   returned so the banner always has something user-friendly to show.
  String _extractLocalizedMessage(Object? raw) {
    if (raw is String) {
      return raw;
    }

    if (raw is Map<String, dynamic>) {
      final en = raw['en'];
      if (en is String && en.isNotEmpty) {
        return en;
      }
      for (final value in raw.values) {
        if (value is String && value.isNotEmpty) {
          return value;
        }
      }
    }

    return AppStrings.tokenLimitExceededMessage;
  }

  Future<void> _forwardChunk(
    Map<String, dynamic> payload,
    int requestGeneration,
  ) async {
    final rawText = payload['text'] as String?;
    if (rawText == null || rawText.isEmpty) return;

    final decrypted = await _decryptField(rawText, context: 'chunk.text');
    if (decrypted == null) return;

    if (!_isStillCurrentGeneration(requestGeneration, context: 'chunk')) return;

    final nestedText = decrypted['text'];
    if (nestedText is! String || nestedText.isEmpty) return;

    developer.log('Decrypted chunk: $nestedText', name: 'AiAssistantBloc');

    add(AiAssistantChunkReceived(nestedText));
  }

  Future<void> _forwardDone(
    Map<String, dynamic> payload,
    int requestGeneration,
  ) async {
    if (_isStillCurrentGeneration(requestGeneration, context: 'done')) {
      add(const AiAssistantResponseCompleted());
    }

    final rawData = payload['data'] as String?;
    if (rawData == null || rawData.isEmpty) return;

    final decrypted = await _decryptField(rawData, context: 'done.data');
    if (decrypted == null) return;

    developer.log(
      'Decrypted done payload: $decrypted',
      name: 'AiAssistantBloc',
    );

    if (!_isStillCurrentGeneration(
      requestGeneration,
      context: 'done.session_id',
    )) {
      return;
    }

    final sessionId = decrypted['session_id'] as String?;
    if (sessionId != null && sessionId.isNotEmpty) {
      developer.log('Session id received: $sessionId', name: 'AiAssistantBloc');
      add(AiAssistantSessionIdReceived(sessionId));
    } else {
      developer.log(
        'Done payload did not contain a session_id: $decrypted',
        name: 'AiAssistantBloc',
      );
    }
  }

  /// Returns whether [requestGeneration] still matches the bloc's current
  /// [_generation]. When it doesn't, the frame belongs to a request made
  /// before the user switched to a different conversation (new chat or a
  /// selected historical session), and should be discarded rather than
  /// applied to the conversation currently on screen.
  bool _isStillCurrentGeneration(
    int requestGeneration, {
    required String context,
  }) {
    if (requestGeneration == _generation) return true;

    developer.log(
      'Discarding stale $context frame from generation $requestGeneration '
      '(current generation: $_generation)',
      name: 'AiAssistantBloc',
    );
    return false;
  }

  /// Decrypts [jwe] (a JWE compact serialization) using the cached e2e key
  /// and returns the resulting JSON map, or `null` if decryption isn't
  /// possible or fails.
  ///
  /// **Key rotation resilience:** if decryption with the cached [_e2eKey]
  /// fails, the key is re-read from secure storage and the decryption is
  /// retried once. This handles the race where a token refresh rotates the
  /// e2e key in storage but the [AiAssistantTokenRefreshed] event has not
  /// yet updated [_e2eKey] (or a chunk encrypted with the new key arrives
  /// before that event is processed). On a successful retry, the cached
  /// key is updated so subsequent chunks use it directly.
  Future<Map<String, dynamic>?> _decryptField(
    String jwe, {
    required String context,
  }) async {
    final key = _e2eKey;
    if (key == null || key.isEmpty) {
      developer.log(
        'Cannot decrypt $context: no e2e key available.',
        name: 'AiAssistantBloc',
      );
      return null;
    }

    try {
      return await _e2eDecryptionService.decrypt(
        encryptedPayload: jwe,
        e2eKey: key,
      );
    } catch (e, stackTrace) {
      // The cached key may be stale if a token refresh rotated the e2e key
      // in storage but the AiAssistantTokenRefreshed event has not yet
      // updated [_e2eKey], OR the backend is still encrypting frames on
      // this connection with the previous key. Build a list of fallback
      // candidates (storage key + previous key), dedupe against the key
      // that just failed, and try each one.
      developer.log(
        'Failed to decrypt $context with cached e2e key; trying fallback '
        'candidates (storage key + previous key).',
        name: 'AiAssistantBloc',
        error: e,
        stackTrace: stackTrace,
      );

      final freshKey = await _tokenStorage.readE2eKey();

      final candidates = <String>[
        if (freshKey != null &&
            freshKey.isNotEmpty &&
            freshKey != key)
          freshKey,
        if (_previousE2eKey != null &&
            _previousE2eKey!.isNotEmpty &&
            _previousE2eKey != key &&
            _previousE2eKey != freshKey)
          _previousE2eKey!,
      ];

      if (candidates.isEmpty) {
        developer.log(
          'No fallback e2e key candidates available for $context.',
          name: 'AiAssistantBloc',
        );
        return null;
      }

      for (final candidate in candidates) {
        try {
          final result = await _e2eDecryptionService.decrypt(
            encryptedPayload: jwe,
            e2eKey: candidate,
          );
          // This candidate worked — promote it to the cache and demote the
          // previous cache to the fallback so any remaining old-key frames
          // can still be decrypted.
          if (candidate != _e2eKey) {
            _previousE2eKey = _e2eKey;
            _e2eKey = candidate;
          }
          developer.log(
            'Decryption of $context succeeded with a fallback e2e key; '
                'cached key updated.',
            name: 'AiAssistantBloc',
          );
          return result;
        } catch (_) {
          // Try the next candidate.
        }
      }

      developer.log(
        'Failed to decrypt $context with all fallback e2e key candidates.',
        name: 'AiAssistantBloc',
      );
      return null;
    }
  }

  Future<void> _disposeWebSocket() async {
    await _statusSubscription?.cancel();
    _statusSubscription = null;
    await _messageSubscription?.cancel();
    _messageSubscription = null;
    await _webSocketClient?.disconnect();
    _webSocketClient?.dispose();
    _webSocketClient = null;
    _e2eKey = null;
    _previousE2eKey = null;
  }
}
