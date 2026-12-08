import 'package:json_annotation/json_annotation.dart';

part 'encrypted_verify_login_otp_response_model.g.dart';

/// Outer response payload returned by the verify-login-otp endpoint.
///
/// The backend encrypts the actual response (user, tokens, e2e key) with the
/// client's ephemeral public key and returns it as a JWE compact serialization
/// string in [encryptedPayload]. The client decrypts it using the matching
/// private key to obtain a [VerifyLoginOtpResponseModel].
@JsonSerializable()
class EncryptedVerifyLoginOtpResponseModel {
  const EncryptedVerifyLoginOtpResponseModel({
    required this.encryptedPayload,
  });

  @JsonKey(name: 'encrypted_payload')
  final String encryptedPayload;

  factory EncryptedVerifyLoginOtpResponseModel.fromJson(
    Map<String, dynamic> json,
  ) =>
      _$EncryptedVerifyLoginOtpResponseModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$EncryptedVerifyLoginOtpResponseModelToJson(this);
}
