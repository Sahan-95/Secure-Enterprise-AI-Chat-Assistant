// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'verify_login_otp_response_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

VerifyLoginOtpResponseModel _$VerifyLoginOtpResponseModelFromJson(
  Map<String, dynamic> json,
) => VerifyLoginOtpResponseModel(
  user: UserResponseModel.fromJson(json['user'] as Map<String, dynamic>),
  e2eKey: json['e2e_key'] as String?,
  accessToken: json['access_token'] as String,
  refreshToken: json['refresh_token'] as String,
  expiresIn: (json['expires_in'] as num?)?.toInt(),
  expiresAt: json['expires_at'] as String?,
);

Map<String, dynamic> _$VerifyLoginOtpResponseModelToJson(
  VerifyLoginOtpResponseModel instance,
) => <String, dynamic>{
  'user': instance.user,
  'e2e_key': instance.e2eKey,
  'access_token': instance.accessToken,
  'refresh_token': instance.refreshToken,
  'expires_in': instance.expiresIn,
  'expires_at': instance.expiresAt,
};

UserResponseModel _$UserResponseModelFromJson(Map<String, dynamic> json) =>
    UserResponseModel(
      sub: json['sub'] as String,
      companyId: json['company_id'] as String,
      companyName: json['company_name'] as String,
      role: json['role'] as String,
      email: json['email'] as String,
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      maxTokens: (json['max_tokens'] as num?)?.toInt(),
      usedTokens: (json['used_tokens'] as num?)?.toInt(),
      remainingTokens: (json['remaining_tokens'] as num?)?.toInt(),
      profileCompleted: json['profile_completed'] as bool?,
    );

Map<String, dynamic> _$UserResponseModelToJson(UserResponseModel instance) =>
    <String, dynamic>{
      'sub': instance.sub,
      'company_id': instance.companyId,
      'company_name': instance.companyName,
      'role': instance.role,
      'email': instance.email,
      'first_name': instance.firstName,
      'last_name': instance.lastName,
      'max_tokens': instance.maxTokens,
      'used_tokens': instance.usedTokens,
      'remaining_tokens': instance.remainingTokens,
      'profile_completed': instance.profileCompleted,
    };
