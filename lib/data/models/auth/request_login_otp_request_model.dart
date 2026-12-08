import 'package:json_annotation/json_annotation.dart';

part 'request_login_otp_request_model.g.dart';

@JsonSerializable()
class RequestLoginOtpRequestModel {
  const RequestLoginOtpRequestModel({required this.email});

  final String email;

  factory RequestLoginOtpRequestModel.fromJson(Map<String, dynamic> json) =>
      _$RequestLoginOtpRequestModelFromJson(json);

  Map<String, dynamic> toJson() => _$RequestLoginOtpRequestModelToJson(this);
}
