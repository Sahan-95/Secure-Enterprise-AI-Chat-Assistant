// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'verify_login_otp_request_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

VerifyLoginOtpRequestModel _$VerifyLoginOtpRequestModelFromJson(
  Map<String, dynamic> json,
) => VerifyLoginOtpRequestModel(
  encryptedPayload: json['encrypted_payload'] as String,
  clientPublicKey: json['client_public_key'] as Map<String, dynamic>,
);

Map<String, dynamic> _$VerifyLoginOtpRequestModelToJson(
  VerifyLoginOtpRequestModel instance,
) => <String, dynamic>{
  'encrypted_payload': instance.encryptedPayload,
  'client_public_key': instance.clientPublicKey,
};
