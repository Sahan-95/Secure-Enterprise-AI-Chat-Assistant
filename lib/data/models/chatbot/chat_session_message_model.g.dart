// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_session_message_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatSessionMessageModel _$ChatSessionMessageModelFromJson(
  Map<String, dynamic> json,
) => ChatSessionMessageModel(
  id: json['id'] as String,
  role: json['role'] as String,
  content: json['content'] as String,
  citations: (json['citations'] as List<dynamic>?)
      ?.map((e) => e as Map<String, dynamic>)
      .toList(),
  createdAt: json['created_at'] as String,
  readAt: json['read_at'] as String?,
);

Map<String, dynamic> _$ChatSessionMessageModelToJson(
  ChatSessionMessageModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'role': instance.role,
  'content': instance.content,
  'citations': instance.citations,
  'created_at': instance.createdAt,
  'read_at': instance.readAt,
};
