import 'package:json_annotation/json_annotation.dart';

part 'verify_login_otp_request_model.g.dart';

/// Request body for the verify-login-otp endpoint.
///
/// The original credentials (`email` + `otp`) are JWE-encrypted with the
/// server's RSA public key and sent as [encryptedPayload]. The server uses
/// the [clientPublicKey] (the ephemeral client RSA public key, in JWK form)
/// to encrypt sensitive fields in its response.
@JsonSerializable()
class VerifyLoginOtpRequestModel {
  const VerifyLoginOtpRequestModel({
    required this.encryptedPayload,
    required this.clientPublicKey,
  });

  /// JWE compact serialization of the encrypted `{email, otp}` payload.
  @JsonKey(name: 'encrypted_payload')
  final String encryptedPayload;

  /// Ephemeral client RSA public key as a JWK map, used by the server to
  /// encrypt the response.
  @JsonKey(name: 'client_public_key')
  final Map<String, dynamic> clientPublicKey;

  factory VerifyLoginOtpRequestModel.fromJson(Map<String, dynamic> json) =>
      _$VerifyLoginOtpRequestModelFromJson(json);

  Map<String, dynamic> toJson() => _$VerifyLoginOtpRequestModelToJson(this);
}
