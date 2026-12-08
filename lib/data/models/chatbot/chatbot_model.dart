import 'package:json_annotation/json_annotation.dart';

part 'chatbot_model.g.dart';

/// Data model representing a single chatbot returned by the `/chatbots`
/// endpoint.
///
/// This is a data-layer representation and is mapped to the domain
/// [ChatAssistantEntity] by the repository.
@JsonSerializable()
class ChatbotModel {
  const ChatbotModel({
    required this.id,
    required this.botType,
    required this.name,
    required this.welcomeMessage,
    this.instructions,
    this.rules,
    this.outputFormat,
    this.themeColor,
    this.tone,
    required this.escalateOnNegative,
    this.escalationQueue,
    required this.isActive,
    required this.logoEnabled,
    required this.hasLogo,
    required this.deploymentScope,
    required this.advancedKbEnabled,
    this.llmProvider,
    this.llmModel,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;

  @JsonKey(name: 'bot_type')
  final String botType;

  final String name;

  @JsonKey(name: 'welcome_message')
  final String welcomeMessage;

  final String? instructions;

  final String? rules;

  @JsonKey(name: 'output_format')
  final String? outputFormat;

  @JsonKey(name: 'theme_color')
  final String? themeColor;

  final String? tone;

  @JsonKey(name: 'escalate_on_negative')
  final bool escalateOnNegative;

  @JsonKey(name: 'escalation_queue')
  final int? escalationQueue;

  @JsonKey(name: 'is_active')
  final bool isActive;

  @JsonKey(name: 'logo_enabled')
  final bool logoEnabled;

  @JsonKey(name: 'has_logo')
  final bool hasLogo;

  @JsonKey(name: 'deployment_scope')
  final String deploymentScope;

  @JsonKey(name: 'advanced_kb_enabled')
  final bool advancedKbEnabled;

  @JsonKey(name: 'llm_provider')
  final String? llmProvider;

  @JsonKey(name: 'llm_model')
  final String? llmModel;

  @JsonKey(name: 'created_at')
  final String createdAt;

  @JsonKey(name: 'updated_at')
  final String updatedAt;

  @JsonKey(name: 'deleted_at')
  final String? deletedAt;

  factory ChatbotModel.fromJson(Map<String, dynamic> json) =>
      _$ChatbotModelFromJson(json);

  Map<String, dynamic> toJson() => _$ChatbotModelToJson(this);
}
