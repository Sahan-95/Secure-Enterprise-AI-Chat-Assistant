import 'package:json_annotation/json_annotation.dart';

part 'verify_login_otp_response_model.g.dart';

/// Response payload returned by the verify-login-otp endpoint on success.
@JsonSerializable()
class VerifyLoginOtpResponseModel {
  const VerifyLoginOtpResponseModel({
    required this.user,
    this.e2eKey,
    required this.accessToken,
    required this.refreshToken,
    this.expiresIn,
    this.expiresAt,
  });

  final UserResponseModel user;

  @JsonKey(name: 'e2e_key')
  final String? e2eKey;

  @JsonKey(name: 'access_token')
  final String accessToken;

  @JsonKey(name: 'refresh_token')
  final String refreshToken;

  /// Token lifetime in seconds, as returned by the backend.
  @JsonKey(name: 'expires_in')
  final int? expiresIn;

  /// Absolute expiry timestamp (ISO 8601), as returned by the backend.
  @JsonKey(name: 'expires_at')
  final String? expiresAt;

  factory VerifyLoginOtpResponseModel.fromJson(Map<String, dynamic> json) =>
      _$VerifyLoginOtpResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$VerifyLoginOtpResponseModelToJson(this);
}

@JsonSerializable()
class UserResponseModel {
  const UserResponseModel({
    required this.sub,
    required this.companyId,
    required this.companyName,
    required this.role,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.maxTokens,
    this.usedTokens,
    this.remainingTokens,
    this.profileCompleted,
  });

  final String sub;

  @JsonKey(name: 'company_id')
  final String companyId;

  @JsonKey(name: 'company_name')
  final String companyName;

  final String role;

  final String email;

  @JsonKey(name: 'first_name')
  final String firstName;

  @JsonKey(name: 'last_name')
  final String lastName;

  @JsonKey(name: 'max_tokens')
  final int? maxTokens;

  @JsonKey(name: 'used_tokens')
  final int? usedTokens;

  @JsonKey(name: 'remaining_tokens')
  final int? remainingTokens;

  @JsonKey(name: 'profile_completed')
  final bool? profileCompleted;

  factory UserResponseModel.fromJson(Map<String, dynamic> json) =>
      _$UserResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$UserResponseModelToJson(this);
}
