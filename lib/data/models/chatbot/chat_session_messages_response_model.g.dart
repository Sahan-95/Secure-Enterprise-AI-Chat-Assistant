// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_session_messages_response_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatSessionMessagesResponseModel _$ChatSessionMessagesResponseModelFromJson(
  Map<String, dynamic> json,
) => ChatSessionMessagesResponseModel(
  data: (json['data'] as List<dynamic>)
      .map((e) => ChatSessionMessageModel.fromJson(e as Map<String, dynamic>))
      .toList(),
  isHumanTyping: json['is_human_typing'] as bool,
  isHumanControlled: json['is_human_controlled'] as bool,
);

Map<String, dynamic> _$ChatSessionMessagesResponseModelToJson(
  ChatSessionMessagesResponseModel instance,
) => <String, dynamic>{
  'data': instance.data,
  'is_human_typing': instance.isHumanTyping,
  'is_human_controlled': instance.isHumanControlled,
};
