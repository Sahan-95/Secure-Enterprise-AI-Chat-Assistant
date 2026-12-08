import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../utils/constants/api_constants.dart';

/// Status of the WebSocket connection used by the AI assistant.
enum ChatWebSocketStatus {
  /// Initial state before any connection attempt.
  initial,

  /// Currently attempting to connect and perform the auth handshake.
  connecting,

  /// Auth handshake succeeded and the channel is ready for messages.
  connected,

  /// The connection was closed or the handshake failed.
  disconnected,
}

/// A thin wrapper around `web_socket_channel` that manages the lifecycle of
/// the AI assistant's real-time WebSocket connection.
///
/// Responsibilities:
/// - Build the WebSocket URL from [ApiConstants.chatbotsBaseUrl].
/// - Send the initial auth message with the provided access token.
/// - Surface connection status changes via [statusStream].
/// - Forward incoming server messages via [messageStream].
/// - Provide a clean [disconnect] method.
///
/// This class intentionally does not depend on BLoC or UI so it can be tested
/// and reused independently.
class ChatWebSocketClient {
  ChatWebSocketClient({
    required String accessToken,
    this.baseUrl = ApiConstants.chatbotsBaseUrl,
  }) : _accessToken = accessToken;

  String _accessToken;
  final String baseUrl;

  WebSocketChannel? _channel;
  final _statusController = StreamController<ChatWebSocketStatus>.broadcast();
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();

  Stream<ChatWebSocketStatus> get statusStream => _statusController.stream;
  Stream<Map<String, dynamic>> get messageStream => _messageController.stream;

  ChatWebSocketStatus _status = ChatWebSocketStatus.initial;

  /// Returns the current connection status synchronously.
  ChatWebSocketStatus get currentStatus => _status;

  /// Establishes the WebSocket connection and sends the auth handshake.
  ///
  /// The URL is constructed from [baseUrl] by replacing `http://` or
  /// `https://` with `ws://` or `wss://` respectively and appending
  /// [ApiConstants.chatPath].
  ///
  /// If already connected, this is a no-op. If a previous channel exists,
  /// it is closed first.
  Future<void> connect() async {
    if (_status == ChatWebSocketStatus.connected ||
        _status == ChatWebSocketStatus.connecting) {
      return;
    }

    await disconnect();
    _updateStatus(ChatWebSocketStatus.connecting);

    try {
      final wsUrl = _buildWebSocketUrl();
      developer.log(
        'Connecting to WebSocket: $wsUrl',
        name: 'ChatWebSocketClient',
      );
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));

      await _channel!.ready;

      _channel!.stream.listen(_onMessage, onError: _onError, onDone: _onDone);

      _sendAuthMessage();
    } catch (e, stackTrace) {
      developer.log(
        'WebSocket connection failed',
        name: 'ChatWebSocketClient',
        error: e,
        stackTrace: stackTrace,
      );
      _updateStatus(ChatWebSocketStatus.disconnected);
    }
  }

  /// Re-authenticates the existing WebSocket connection with [newAccessToken].
  ///
  /// Called by the BLoC when [TokenRefreshNotifier] signals that the access
  /// token has been refreshed. If the channel is still open, a new `auth`
  /// frame is sent on the same channel without tearing it down. If the
  /// channel has been closed, this falls back to a full [connect].
  Future<void> reauth(String newAccessToken) async {
    _accessToken = newAccessToken;

    final channel = _channel;
    if (channel != null &&
        _status != ChatWebSocketStatus.disconnected &&
        _status != ChatWebSocketStatus.initial) {
      // Channel is still alive — just re-send the auth frame.
      developer.log(
        'Re-authenticating WebSocket with refreshed token',
        name: 'ChatWebSocketClient',
      );
      _sendAuthMessage();
    } else {
      // Channel is gone — do a full connect with the new token.
      developer.log(
        'WebSocket channel unavailable, performing full reconnect '
        'with refreshed token',
        name: 'ChatWebSocketClient',
      );
      await connect();
    }
  }

  /// Sends a JSON message to the server.
  ///
  /// Does nothing if the channel is not currently connected.
  void send(Map<String, dynamic> message) {
    final channel = _channel;
    if (channel == null || _status != ChatWebSocketStatus.connected) {
      developer.log(
        'Attempted to send while WebSocket is not connected '
        '(status: $_status, hasChannel: ${channel != null})',
        name: 'ChatWebSocketClient',
      );
      return;
    }

    try {
      final encoded = jsonEncode(message);
      developer.log(
        'Sending WebSocket message: $encoded',
        name: 'ChatWebSocketClient',
      );
      channel.sink.add(encoded);
    } catch (e, stackTrace) {
      developer.log(
        'Failed to send WebSocket message',
        name: 'ChatWebSocketClient',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Closes the underlying WebSocket channel and resets the status.
  Future<void> disconnect() async {
    final channel = _channel;
    _channel = null;

    if (channel != null) {
      await channel.sink.close();
    }

    _updateStatus(ChatWebSocketStatus.disconnected);
  }

  /// Releases the internal stream controllers.
  ///
  /// Call this when the client is no longer needed (e.g. BLoC close).
  void dispose() {
    _statusController.close();
    _messageController.close();
  }

  void _onMessage(dynamic data) {
    try {
      final payload = jsonDecode(data as String) as Map<String, dynamic>;
      developer.log(
        'WebSocket message received: $payload',
        name: 'ChatWebSocketClient',
      );
      final type = payload['type'] as String?;

      if (type == 'connected') {
        _updateStatus(ChatWebSocketStatus.connected);
      }

      _messageController.add(payload);
    } catch (e, stackTrace) {
      developer.log(
        'Failed to parse WebSocket message',
        name: 'ChatWebSocketClient',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  void _onError(Object error, StackTrace stackTrace) {
    developer.log(
      'WebSocket error',
      name: 'ChatWebSocketClient',
      error: error,
      stackTrace: stackTrace,
    );
    _updateStatus(ChatWebSocketStatus.disconnected);
  }

  void _onDone() {
    if (_status != ChatWebSocketStatus.disconnected) {
      _updateStatus(ChatWebSocketStatus.disconnected);
    }
  }

  void _sendAuthMessage() {
    final message = {'type': 'auth', 'token': _accessToken};
    final encoded = jsonEncode(message);
    developer.log(
      'Sending auth message: $encoded',
      name: 'ChatWebSocketClient',
    );
    _channel?.sink.add(encoded);
  }

  void _updateStatus(ChatWebSocketStatus status) {
    if (_status == status) return;
    _status = status;
    _statusController.add(status);
  }

  String _buildWebSocketUrl() {
    final url = baseUrl
        .replaceFirst('http://', 'ws://')
        .replaceFirst('https://', 'wss://');
    return '$url${ApiConstants.chatPath}';
  }
}
