// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chatbot_session_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatbotSessionModel _$ChatbotSessionModelFromJson(Map<String, dynamic> json) =>
    ChatbotSessionModel(
      id: json['id'] as String,
      firstMessagePreview: json['first_message_preview'] as String?,
      lastActiveAt: json['last_active_at'] as String?,
      createdAt: json['created_at'] as String,
      isHumanControlled: json['is_human_controlled'] as bool,
      channel: json['channel'] as String?,
    );

Map<String, dynamic> _$ChatbotSessionModelToJson(
  ChatbotSessionModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'first_message_preview': instance.firstMessagePreview,
  'last_active_at': instance.lastActiveAt,
  'created_at': instance.createdAt,
  'is_human_controlled': instance.isHumanControlled,
  'channel': instance.channel,
};
