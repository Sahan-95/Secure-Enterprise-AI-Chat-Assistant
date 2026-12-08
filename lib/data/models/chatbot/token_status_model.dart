import 'package:json_annotation/json_annotation.dart';

part 'token_status_model.g.dart';

/// Data model representing the body of the `data` field returned by the
/// `/chatbots/{chatbot_id}/token-status` endpoint.
///
/// Mapped to the domain [TokenStatusEntity] by the repository.
@JsonSerializable()
class TokenStatusModel {
  const TokenStatusModel({
    required this.exceeded,
    required this.creditsUsed,
    required this.maxCredits,
    required this.creditsAvailable,
    required this.percentage,
  });

  final bool exceeded;

  @JsonKey(name: 'credits_used')
  final double creditsUsed;

  @JsonKey(name: 'max_credits')
  final double maxCredits;

  @JsonKey(name: 'credits_available')
  final double creditsAvailable;

  final double percentage;

  factory TokenStatusModel.fromJson(Map<String, dynamic> json) =>
      _$TokenStatusModelFromJson(json);

  Map<String, dynamic> toJson() => _$TokenStatusModelToJson(this);
}
