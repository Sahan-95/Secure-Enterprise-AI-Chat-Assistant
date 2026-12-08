import 'package:equatable/equatable.dart';

/// Domain entity representing the token-credit status returned by the
/// `/chatbots/{chatbot_id}/token-status` endpoint.
///
/// Carries the same information as the data-layer
/// `TokenStatusModel`, but as a plain domain object with no serialization
/// concerns. The [exceeded] flag drives whether the chat stays blocked.
class TokenStatusEntity extends Equatable {
  const TokenStatusEntity({
    required this.exceeded,
    required this.creditsUsed,
    required this.maxCredits,
    required this.creditsAvailable,
    required this.percentage,
  });

  /// `true` when the company's allocated credits have been used up and
  /// the chat should remain blocked.
  final bool exceeded;

  /// Credits consumed so far in the current billing period.
  final double creditsUsed;

  /// Maximum credits allocated for the current billing period.
  final double maxCredits;

  /// Credits remaining in the current billing period.
  final double creditsAvailable;

  /// Percentage of credits used (`0.0` – `100.0`).
  final double percentage;

  @override
  List<Object?> get props => [
        exceeded,
        creditsUsed,
        maxCredits,
        creditsAvailable,
        percentage,
      ];
}
