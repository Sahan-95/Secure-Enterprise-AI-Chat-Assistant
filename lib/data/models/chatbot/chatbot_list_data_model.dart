import 'package:json_annotation/json_annotation.dart';

import 'chatbot_model.dart';

part 'chatbot_list_data_model.g.dart';

/// Data model for the `data` payload returned by the `/chatbots` endpoint.
///
/// The backend wraps the list in an object that also reports the [total]
/// count, so we deserialize it with a dedicated model rather than a raw
/// `List`.
@JsonSerializable()
class ChatbotListDataModel {
  const ChatbotListDataModel({
    required this.total,
    required this.items,
  });

  /// Total number of bots matching the query.
  final int total;

  /// The list of bots returned for the current page.
  final List<ChatbotModel> items;

  factory ChatbotListDataModel.fromJson(Map<String, dynamic> json) =>
      _$ChatbotListDataModelFromJson(json);

  Map<String, dynamic> toJson() => _$ChatbotListDataModelToJson(this);
}
