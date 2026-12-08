import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import '../../core/utils/constants/api_constants.dart';
import '../models/auth/encrypted_verify_login_otp_response_model.dart';
import '../models/auth/login_otp_response_model.dart';
import '../models/auth/request_login_otp_request_model.dart';
import '../models/auth/server_public_key_response_model.dart';
import '../models/auth/verify_login_otp_request_model.dart';
import '../models/base/base_response_model.dart';

part 'auth_service.g.dart';

/// Retrofit service for authentication-related endpoints.
@RestApi()
abstract class AuthService {
  factory AuthService(Dio dio, {String baseUrl}) = _AuthService;

  /// Requests a login OTP to be sent to the provided email address.
  @POST(ApiConstants.requestLoginOtp)
  Future<BaseResponseModel<LoginOtpResponseModel>> requestLoginOtp(
    @Body() RequestLoginOtpRequestModel request,
  );

  /// Verifies the OTP entered by the user.
  ///
  /// The response `data` contains an `encrypted_payload` (JWE) that the client
  /// decrypts with its ephemeral private key to obtain the user, tokens and
  /// e2e key.
  @POST(ApiConstants.verifyLoginOtp)
  Future<BaseResponseModel<EncryptedVerifyLoginOtpResponseModel>> verifyLoginOtp(
    @Body() VerifyLoginOtpRequestModel request,
  );

  /// Fetches the server's public RSA key (JWK) used for cryptographic
  /// operations such as verifying/decrypting tokens.
  @GET(ApiConstants.serverPublicKey)
  Future<BaseResponseModel<ServerPublicKeyResponseModel>> getServerPublicKey();
}
