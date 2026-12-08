// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chatbot_list_data_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatbotListDataModel _$ChatbotListDataModelFromJson(
  Map<String, dynamic> json,
) => ChatbotListDataModel(
  total: (json['total'] as num).toInt(),
  items: (json['items'] as List<dynamic>)
      .map((e) => ChatbotModel.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$ChatbotListDataModelToJson(
  ChatbotListDataModel instance,
) => <String, dynamic>{'total': instance.total, 'items': instance.items};
