import 'package:json_annotation/json_annotation.dart';

part 'server_public_key_response_model.g.dart';

/// Response payload returned by the `/auth/public-key` endpoint.
///
/// Mirrors the JSON Web Key (JWK) shape returned by the backend:
/// `{ "alg": "RS256", "kty": "RSA", "n": "...", "e": "AQAB" }`.
@JsonSerializable()
class ServerPublicKeyResponseModel {
  const ServerPublicKeyResponseModel({
    required this.alg,
    required this.kty,
    required this.n,
    required this.e,
  });

  final String alg;
  final String kty;
  final String n;
  final String e;

  factory ServerPublicKeyResponseModel.fromJson(Map<String, dynamic> json) =>
      _$ServerPublicKeyResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$ServerPublicKeyResponseModelToJson(this);
}
