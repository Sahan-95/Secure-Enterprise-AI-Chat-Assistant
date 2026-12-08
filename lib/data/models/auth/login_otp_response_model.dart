import 'package:json_annotation/json_annotation.dart';

part 'login_otp_response_model.g.dart';

@JsonSerializable()
class LoginOtpResponseModel {
  const LoginOtpResponseModel({required this.message});

  final String message;

  factory LoginOtpResponseModel.fromJson(Map<String, dynamic> json) =>
      _$LoginOtpResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$LoginOtpResponseModelToJson(this);
}
