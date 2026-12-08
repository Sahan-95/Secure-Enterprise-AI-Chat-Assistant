import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/chatbot_session_entity.dart';

/// Keys used to persist chatbot-related data.
abstract final class _ChatbotKeys {
  const _ChatbotKeys._();

  static const String corporateChatbotId = 'corporate_chatbot_id';
  static const String recentChatSessions = 'recent_chat_sessions';
  static const String tokenLimitExceeded = 'token_limit_exceeded';
}

/// Persistent storage for chatbot-related data.
///
/// Uses [FlutterSecureStorage] so the corporate assistant id and cached
/// session history are encrypted at rest.
class ChatbotStorage {
  const ChatbotStorage(this._storage);

  final FlutterSecureStorage _storage;

  /// Persists the corporate assistant id.
  Future<void> saveCorporateChatbotId(String id) async {
    await _storage.write(key: _ChatbotKeys.corporateChatbotId, value: id);
  }

  /// Returns the stored corporate assistant id, or `null` if none exists.
  Future<String?> readCorporateChatbotId() async {
    return _storage.read(key: _ChatbotKeys.corporateChatbotId);
  }

  /// Persists the cached recent chat sessions as JSON.
  Future<void> saveRecentSessions(List<ChatbotSessionEntity> sessions) async {
    final json = jsonEncode(
      sessions.map(_sessionToJson).toList(growable: false),
    );
    await _storage.write(key: _ChatbotKeys.recentChatSessions, value: json);
  }

  /// Returns the cached recent chat sessions, or an empty list if none exist.
  Future<List<ChatbotSessionEntity>> readRecentSessions() async {
    final json = await _storage.read(key: _ChatbotKeys.recentChatSessions);
    if (json == null || json.isEmpty) {
      return const [];
    }

    try {
      final list = jsonDecode(json) as List<dynamic>;
      return list
          .map((e) => _sessionFromJson(e as Map<String, dynamic>))
          .toList(growable: false);
    } catch (_) {
      await clearRecentSessions();
      return const [];
    }
  }

  /// Deletes the cached recent chat sessions.
  Future<void> clearRecentSessions() async {
    await _storage.delete(key: _ChatbotKeys.recentChatSessions);
  }

  /// Deletes the stored corporate assistant id and cached sessions.
  Future<void> clear() async {
    await _storage.delete(key: _ChatbotKeys.corporateChatbotId);
    await _storage.delete(key: _ChatbotKeys.recentChatSessions);
    await _storage.delete(key: _ChatbotKeys.tokenLimitExceeded);
  }

  /// Persists whether the company's AI credits are currently exceeded.
  ///
  /// Set to `true` when the WebSocket returns a `token_limit_exceeded`
  /// error, and cleared when the token-status API reports `exceeded ==
  /// false`. Survives app restarts so the AI assistant can re-check the
  /// status on the next launch instead of waiting for the next chat
  /// message to trigger the error again.
  Future<void> saveTokenLimitExceeded(bool exceeded) async {
    await _storage.write(
      key: _ChatbotKeys.tokenLimitExceeded,
      value: exceeded.toString(),
    );
  }

  /// Returns the persisted `token_limit_exceeded` flag, or `false` if
  /// none is stored.
  Future<bool> readTokenLimitExceeded() async {
    final value = await _storage.read(key: _ChatbotKeys.tokenLimitExceeded);
    return value == 'true';
  }

  /// Clears the persisted `token_limit_exceeded` flag.
  Future<void> clearTokenLimitExceeded() async {
    await _storage.delete(key: _ChatbotKeys.tokenLimitExceeded);
  }

  Map<String, dynamic> _sessionToJson(ChatbotSessionEntity session) {
    return {
      'id': session.id,
      'first_message_preview': session.firstMessagePreview,
      'last_active_at': session.lastActiveAt,
      'created_at': session.createdAt,
      'is_human_controlled': session.isHumanControlled,
      'channel': session.channel,
    };
  }

  ChatbotSessionEntity _sessionFromJson(Map<String, dynamic> json) {
    return ChatbotSessionEntity(
      id: json['id'] as String,
      firstMessagePreview: json['first_message_preview'] as String?,
      lastActiveAt: json['last_active_at'] as String?,
      createdAt: json['created_at'] as String,
      isHumanControlled: json['is_human_controlled'] as bool,
      channel: json['channel'] as String?,
    );
  }
}
