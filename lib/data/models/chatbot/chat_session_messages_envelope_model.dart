import 'package:json_annotation/json_annotation.dart';

part 'chat_session_messages_envelope_model.g.dart';

/// Data model representing the raw (still-encrypted) `data` object returned
/// by `/chatbots/:chatbot_id/sessions/:session_id/messages`.
///
/// The endpoint's outer response body is:
/// ```json
/// {
///   "success": true,
///   "status_code": 200,
///   "data": { "data": "<jwe-compact-serialization>" },
///   "error": null
/// }
/// ```
///
/// i.e. the outer `data` field is itself an *object* wrapping a single
/// `data` string field, which is a JWE compact serialization that decrypts
/// to a [ChatSessionMessagesResponseModel]. This model exists purely to
/// unwrap that one level of nesting before decryption; it intentionally has
/// no knowledge of the encrypted payload's contents.
@JsonSerializable()
class ChatSessionMessagesEnvelopeModel {
  const ChatSessionMessagesEnvelopeModel({required this.data});

  /// JWE compact serialization. Decrypt with [E2eDecryptionService] to get
  /// the plaintext JSON matching [ChatSessionMessagesResponseModel].
  final String data;

  factory ChatSessionMessagesEnvelopeModel.fromJson(
    Map<String, dynamic> json,
  ) =>
      _$ChatSessionMessagesEnvelopeModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$ChatSessionMessagesEnvelopeModelToJson(this);
}