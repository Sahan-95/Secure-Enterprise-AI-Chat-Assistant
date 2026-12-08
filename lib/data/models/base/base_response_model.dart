import 'package:json_annotation/json_annotation.dart';

part 'base_response_model.g.dart';

/// Generic base response model returned by every backend endpoint.
///
/// [T] is the type of the nested `data` payload. Retrofit will use a
/// type helper to deserialize it automatically via json_serializable.
@JsonSerializable(genericArgumentFactories: true)
class BaseResponseModel<T> {
  const BaseResponseModel({
    required this.success,
    required this.statusCode,
    this.data,
    this.error,
  });

  final bool success;

  @JsonKey(name: 'status_code')
  final int statusCode;

  final T? data;

  final ErrorModel? error;

  factory BaseResponseModel.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) fromJsonT,
  ) =>
      _$BaseResponseModelFromJson(json, fromJsonT);

  Map<String, dynamic> toJson(Object? Function(T value) toJsonT) =>
      _$BaseResponseModelToJson(this, toJsonT);
}

@JsonSerializable()
class ErrorModel {
  const ErrorModel({
    this.type,
    required this.message,
    this.correlationId,
  });

  final String? type;
  final String message;

  @JsonKey(name: 'correlation_id')
  final String? correlationId;

  factory ErrorModel.fromJson(Map<String, dynamic> json) =>
      _$ErrorModelFromJson(json);

  Map<String, dynamic> toJson() => _$ErrorModelToJson(this);
}
