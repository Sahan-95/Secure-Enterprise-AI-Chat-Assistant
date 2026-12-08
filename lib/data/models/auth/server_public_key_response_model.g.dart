// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_public_key_response_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ServerPublicKeyResponseModel _$ServerPublicKeyResponseModelFromJson(
  Map<String, dynamic> json,
) => ServerPublicKeyResponseModel(
  alg: json['alg'] as String,
  kty: json['kty'] as String,
  n: json['n'] as String,
  e: json['e'] as String,
);

Map<String, dynamic> _$ServerPublicKeyResponseModelToJson(
  ServerPublicKeyResponseModel instance,
) => <String, dynamic>{
  'alg': instance.alg,
  'kty': instance.kty,
  'n': instance.n,
  'e': instance.e,
};
