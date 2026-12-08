import 'package:json_annotation/json_annotation.dart';

part 'chatbot_session_model.g.dart';

/// Data model representing a single chatbot session returned by the
/// `/chatbots/:chatbot_id/sessions` endpoint.
@JsonSerializable()
class ChatbotSessionModel {
  const ChatbotSessionModel({
    required this.id,
    this.firstMessagePreview,
    this.lastActiveAt,
    required this.createdAt,
    required this.isHumanControlled,
    this.channel,
  });

  final String id;

  @JsonKey(name: 'first_message_preview')
  final String? firstMessagePreview;

  @JsonKey(name: 'last_active_at')
  final String? lastActiveAt;

  @JsonKey(name: 'created_at')
  final String createdAt;

  @JsonKey(name: 'is_human_controlled')
  final bool isHumanControlled;

  final String? channel;

  factory ChatbotSessionModel.fromJson(Map<String, dynamic> json) =>
      _$ChatbotSessionModelFromJson(json);

  Map<String, dynamic> toJson() => _$ChatbotSessionModelToJson(this);
}
