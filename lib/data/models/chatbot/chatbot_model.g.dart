// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chatbot_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatbotModel _$ChatbotModelFromJson(Map<String, dynamic> json) => ChatbotModel(
  id: json['id'] as String,
  botType: json['bot_type'] as String,
  name: json['name'] as String,
  welcomeMessage: json['welcome_message'] as String,
  instructions: json['instructions'] as String?,
  rules: json['rules'] as String?,
  outputFormat: json['output_format'] as String?,
  themeColor: json['theme_color'] as String?,
  tone: json['tone'] as String?,
  escalateOnNegative: json['escalate_on_negative'] as bool,
  escalationQueue: (json['escalation_queue'] as num?)?.toInt(),
  isActive: json['is_active'] as bool,
  logoEnabled: json['logo_enabled'] as bool,
  hasLogo: json['has_logo'] as bool,
  deploymentScope: json['deployment_scope'] as String,
  advancedKbEnabled: json['advanced_kb_enabled'] as bool,
  llmProvider: json['llm_provider'] as String?,
  llmModel: json['llm_model'] as String?,
  createdAt: json['created_at'] as String,
  updatedAt: json['updated_at'] as String,
  deletedAt: json['deleted_at'] as String?,
);

Map<String, dynamic> _$ChatbotModelToJson(ChatbotModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'bot_type': instance.botType,
      'name': instance.name,
      'welcome_message': instance.welcomeMessage,
      'instructions': instance.instructions,
      'rules': instance.rules,
      'output_format': instance.outputFormat,
      'theme_color': instance.themeColor,
      'tone': instance.tone,
      'escalate_on_negative': instance.escalateOnNegative,
      'escalation_queue': instance.escalationQueue,
      'is_active': instance.isActive,
      'logo_enabled': instance.logoEnabled,
      'has_logo': instance.hasLogo,
      'deployment_scope': instance.deploymentScope,
      'advanced_kb_enabled': instance.advancedKbEnabled,
      'llm_provider': instance.llmProvider,
      'llm_model': instance.llmModel,
      'created_at': instance.createdAt,
      'updated_at': instance.updatedAt,
      'deleted_at': instance.deletedAt,
    };
