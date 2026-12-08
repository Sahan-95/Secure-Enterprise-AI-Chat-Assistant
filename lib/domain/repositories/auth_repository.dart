import '../../core/network/api_result.dart';
import '../entities/auth_user_entity.dart';
import '../entities/login_otp_entity.dart';
import '../entities/server_public_key_entity.dart';

/// Repository contract for authentication operations.
abstract class AuthRepository {
  /// Requests a login OTP for the given [email].
  Future<ApiResult<LoginOtpEntity>> requestLoginOtp(String email);

  /// Verifies the OTP for the given [email].
  ///
  /// [encryptedPayload] is the JWE-encrypted `{email, otp}` payload (encrypted
  /// with the server's RSA public key). [clientPublicKey] is the ephemeral
  /// client RSA public key (JWK map) the server uses to encrypt its response.
  /// [clientPrivateKeyJwk] is the full client keypair (JWK map with private
  /// fields) used to decrypt the server's encrypted response.
  Future<ApiResult<VerifyLoginOtpEntity>> verifyLoginOtp({
    required String encryptedPayload,
    required Map<String, dynamic> clientPublicKey,
    required Map<String, dynamic> clientPrivateKeyJwk,
  });

  /// Fetches the server's public RSA key used for cryptographic operations.
  Future<ApiResult<ServerPublicKeyEntity>> getServerPublicKey();
}
