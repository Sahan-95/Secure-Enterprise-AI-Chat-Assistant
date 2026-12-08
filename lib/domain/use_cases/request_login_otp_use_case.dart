import '../../core/network/api_result.dart';
import '../entities/login_otp_entity.dart';
import '../repositories/auth_repository.dart';

/// Use case that coordinates requesting a login OTP.
class RequestLoginOtpUseCase {
  const RequestLoginOtpUseCase(this._repository);

  final AuthRepository _repository;

  Future<ApiResult<LoginOtpEntity>> call(String email) {
    return _repository.requestLoginOtp(email);
  }
}
