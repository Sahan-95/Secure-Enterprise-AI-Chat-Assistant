import 'package:dio/dio.dart';
import '../../core/network/api_result.dart';
import '../../core/network/exceptions/app_exception.dart';
import '../models/auth/encrypted_verify_login_otp_response_model.dart';
import '../models/auth/login_otp_response_model.dart';
import '../models/auth/request_login_otp_request_model.dart';
import '../models/auth/server_public_key_response_model.dart';
import '../models/auth/verify_login_otp_request_model.dart';
import '../services/auth_service.dart';

/// Remote data source that delegates authentication API calls to [AuthService].
///
/// All responses are mapped to [ApiResult] so that exceptions are handled in a
/// single, predictable way for the rest of the app.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._authService);

  final AuthService _authService;

  Future<ApiResult<LoginOtpResponseModel>> requestLoginOtp(String email) async {
    try {
      final response = await _authService.requestLoginOtp(
        RequestLoginOtpRequestModel(email: email),
      );

      if (response.success && response.data != null) {
        return ApiSuccess(response.data!);
      }

      return ApiFailureResult(
        ApiFailure(
          message: response.error?.message ?? 'Failed to request login OTP.',
          type: response.error?.type,
          correlationId: response.error?.correlationId,
          statusCode: response.statusCode,
        ),
      );
    } on DioException catch (e) {
      return _mapDioException(e);
    } on AppException catch (e) {
      return _mapAppException(e);
    } catch (e) {
      return const ApiFailureResult(
        ApiFailure(message: 'Something went wrong. Please try again.'),
      );
    }
  }

  Future<ApiResult<EncryptedVerifyLoginOtpResponseModel>> verifyLoginOtp(
    VerifyLoginOtpRequestModel request,
  ) async {
    try {
      final response = await _authService.verifyLoginOtp(request);

      if (response.success && response.data != null) {
        return ApiSuccess(response.data!);
      }

      return ApiFailureResult(
        ApiFailure(
          message: response.error?.message ?? 'Failed to verify login OTP.',
          type: response.error?.type,
          correlationId: response.error?.correlationId,
          statusCode: response.statusCode,
        ),
      );
    } on DioException catch (e) {
      return _mapDioException(e);
    } on AppException catch (e) {
      return _mapAppException(e);
    } catch (e) {
      return const ApiFailureResult(
        ApiFailure(message: 'Something went wrong. Please try again.'),
      );
    }
  }

  /// Fetches the server's public RSA key from the backend.
  Future<ApiResult<ServerPublicKeyResponseModel>> getServerPublicKey() async {
    try {
      final response = await _authService.getServerPublicKey();

      if (response.success && response.data != null) {
        // ignore: avoid_print
        print('─── SERVER PUBLIC KEY ─────────────────────────────');
        // ignore: avoid_print
        print('alg: ${response.data!.alg}');
        // ignore: avoid_print
        print('kty: ${response.data!.kty}');
        // ignore: avoid_print
        print('n:   ${response.data!.n}');
        // ignore: avoid_print
        print('e:   ${response.data!.e}');
        // ignore: avoid_print
        print('───────────────────────────────────────────────────');
        return ApiSuccess(response.data!);
      }

      return ApiFailureResult(
        ApiFailure(
          message: response.error?.message ?? 'Failed to load server public key.',
          type: response.error?.type,
          correlationId: response.error?.correlationId,
          statusCode: response.statusCode,
        ),
      );
    } on DioException catch (e) {
      return _mapDioException(e);
    } on AppException catch (e) {
      return _mapAppException(e);
    } catch (e) {
      return const ApiFailureResult(
        ApiFailure(message: 'Something went wrong. Please try again.'),
      );
    }
  }

  /// The [ErrorInterceptor] wraps every Dio error into an [AppException]
  /// and stores it in [DioException.error]. Retrofit throws a
  /// [DioException] for non-2xx responses, so we must unwrap the
  /// [AppException] here to preserve the backend's status code, type and
  /// message for the rest of the pipeline.
  ApiFailureResult<T> _mapDioException<T>(DioException e) {
    final appException = e.error;
    if (appException is AppException) {
      return ApiFailureResult(
        ApiFailure(
          message: appException.message,
          statusCode: appException.statusCode,
          type: appException is ServerException ? appException.errorType : null,
          correlationId:
              appException is ServerException ? appException.correlationId : null,
        ),
      );
    }

    return ApiFailureResult(
      ApiFailure(
        message: e.message ?? 'Something went wrong. Please try again.',
        statusCode: e.response?.statusCode,
      ),
    );
  }

  ApiFailureResult<T> _mapAppException<T>(AppException e) {
    return ApiFailureResult(
      ApiFailure(
        message: e.message,
        statusCode: e.statusCode,
        type: e is ServerException ? e.errorType : null,
        correlationId: e is ServerException ? e.correlationId : null,
      ),
    );
  }
}
