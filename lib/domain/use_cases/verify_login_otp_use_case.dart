import '../../core/network/api_result.dart';
import '../entities/auth_user_entity.dart';
import '../repositories/auth_repository.dart';

/// Verifies the OTP entered by the user and returns the authenticated user
/// along with access and refresh tokens.
///
/// The caller is responsible for JWE-encrypting the `{email, otp}` payload
/// with the server's RSA public key before invoking this use case, and for
/// providing the ephemeral client public key the server uses to encrypt its
/// response.
class VerifyLoginOtpUseCase {
  const VerifyLoginOtpUseCase(this._repository);

  final AuthRepository _repository;

  Future<ApiResult<VerifyLoginOtpEntity>> call({
    required String encryptedPayload,
    required Map<String, dynamic> clientPublicKey,
    required Map<String, dynamic> clientPrivateKeyJwk,
  }) {
    return _repository.verifyLoginOtp(
      encryptedPayload: encryptedPayload,
      clientPublicKey: clientPublicKey,
      clientPrivateKeyJwk: clientPrivateKeyJwk,
    );
  }
}
