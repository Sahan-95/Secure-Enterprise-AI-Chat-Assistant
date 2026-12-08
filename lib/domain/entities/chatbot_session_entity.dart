import 'package:equatable/equatable.dart';

/// Domain entity representing a single chatbot session returned by the
/// `/chatbots/:chatbot_id/sessions` endpoint.
class ChatbotSessionEntity extends Equatable {
  const ChatbotSessionEntity({
    required this.id,
    this.firstMessagePreview,
    this.lastActiveAt,
    required this.createdAt,
    required this.isHumanControlled,
    this.channel,
  });

  /// Unique session identifier.
  final String id;

  /// Preview text of the most recent message in the session.
  ///
  /// May be `null` if the session has no messages yet, or an encrypted JWE
  /// string that the repository decrypts before mapping to this entity.
  final String? firstMessagePreview;

  /// ISO-8601 timestamp of the last activity in the session.
  final String? lastActiveAt;

  /// ISO-8601 timestamp of when the session was created.
  final String createdAt;

  /// Whether a human agent has taken control of the session.
  final bool isHumanControlled;

  /// Optional communication channel identifier.
  final String? channel;

  @override
  List<Object?> get props => [
        id,
        firstMessagePreview,
        lastActiveAt,
        createdAt,
        isHumanControlled,
        channel,
      ];
}
