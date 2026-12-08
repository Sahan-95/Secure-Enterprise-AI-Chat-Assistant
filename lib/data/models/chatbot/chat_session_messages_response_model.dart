import 'package:json_annotation/json_annotation.dart';

import 'chat_session_message_model.dart';

part 'chat_session_messages_response_model.g.dart';

/// Data model representing the nested `data` object returned by
/// `/chatbots/:chatbot_id/sessions/:session_id/messages`.
///
/// It contains the list of messages plus flags indicating whether a human
/// is currently typing or controlling the session.
///
/// The backend returns this object as a JWE-encrypted string inside the
/// outer response's `data` field, so this model is used *after* that
/// string is decrypted and parsed as JSON.
@JsonSerializable()
class ChatSessionMessagesResponseModel {
  const ChatSessionMessagesResponseModel({
    required this.data,
    required this.isHumanTyping,
    required this.isHumanControlled,
  });

  /// The historical messages for this session.
  final List<ChatSessionMessageModel> data;

  @JsonKey(name: 'is_human_typing')
  final bool isHumanTyping;

  @JsonKey(name: 'is_human_controlled')
  final bool isHumanControlled;

  factory ChatSessionMessagesResponseModel.fromJson(
    Map<String, dynamic> json,
  ) =>
      _$ChatSessionMessagesResponseModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$ChatSessionMessagesResponseModelToJson(this);
}
