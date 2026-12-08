import 'package:json_annotation/json_annotation.dart';

part 'chat_session_message_model.g.dart';

/// Data model representing a single historical chat message returned by
/// the `/chatbots/:chatbot_id/sessions/:session_id/messages` endpoint.
@JsonSerializable()
class ChatSessionMessageModel {
  const ChatSessionMessageModel({
    required this.id,
    required this.role,
    required this.content,
    this.citations,
    required this.createdAt,
    this.readAt,
  });

  final String id;

  /// Sender role. Expected values: `user` or `assistant`.
  final String role;

  /// Plaintext message content.
  final String content;

  /// Optional list of citation objects attached to assistant messages.
  final List<Map<String, dynamic>>? citations;

  @JsonKey(name: 'created_at')
  final String createdAt;

  @JsonKey(name: 'read_at')
  final String? readAt;

  factory ChatSessionMessageModel.fromJson(Map<String, dynamic> json) =>
      _$ChatSessionMessageModelFromJson(json);

  Map<String, dynamic> toJson() => _$ChatSessionMessageModelToJson(this);
}
