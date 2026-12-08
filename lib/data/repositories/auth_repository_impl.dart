import '../../core/network/api_result.dart';
import '../../core/security/jwe_encryption_service.dart';
import '../../domain/entities/auth_user_entity.dart';
import '../../domain/entities/login_otp_entity.dart';
import '../../domain/entities/server_public_key_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../data_sources/auth_remote_data_source.dart';
import '../models/auth/verify_login_otp_request_model.dart';
import '../models/auth/verify_login_otp_response_model.dart';

/// Concrete implementation of [AuthRepository].
///
/// Maps data models to domain entities and delegates network work to the
/// remote data source.
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remoteDataSource, this._jweEncryptionService);

  final AuthRemoteDataSource _remoteDataSource;
  final JweEncryptionService _jweEncryptionService;

  @override
  Future<ApiResult<LoginOtpEntity>> requestLoginOtp(String email) async {
    final result = await _remoteDataSource.requestLoginOtp(email);

    return result.map(
      success: (value) =>
          ApiSuccess(LoginOtpEntity(message: value.data.message)),
      failure: (value) => ApiFailureResult(value.error),
    );
  }

  @override
  Future<ApiResult<VerifyLoginOtpEntity>> verifyLoginOtp({
    required String encryptedPayload,
    required Map<String, dynamic> clientPublicKey,
    required Map<String, dynamic> clientPrivateKeyJwk,
  }) async {
    final result = await _remoteDataSource.verifyLoginOtp(
      VerifyLoginOtpRequestModel(
        encryptedPayload: encryptedPayload,
        clientPublicKey: clientPublicKey,
      ),
    );

    switch (result) {
      case ApiSuccess(:final data):
        // Decrypt the JWE-encrypted response payload using the client's
        // ephemeral private key, then parse it into the response model.
        try {
          final decryptedJson = await _jweEncryptionService.decrypt(
            jwe: data.encryptedPayload,
            clientPrivateKeyJwk: clientPrivateKeyJwk,
          );

          final response = VerifyLoginOtpResponseModel.fromJson(decryptedJson);

          // Parse the backend's `expires_at` ISO 8601 string into a DateTime.
          // Falls back to null if the field is absent or unparseable —
          // AuthTokenStorage will use its 15-minute default in that case.
          final expiresAt = response.expiresAt != null
              ? DateTime.tryParse(response.expiresAt!)
              : null;

          return ApiSuccess(
            VerifyLoginOtpEntity(
              user: AuthUserEntity(
                sub: response.user.sub,
                companyId: response.user.companyId,
                companyName: response.user.companyName,
                role: response.user.role,
                email: response.user.email,
                firstName: response.user.firstName,
                lastName: response.user.lastName,
                maxTokens: response.user.maxTokens,
                usedTokens: response.user.usedTokens,
                remainingTokens: response.user.remainingTokens,
                profileCompleted: response.user.profileCompleted,
              ),
              e2eKey: response.e2eKey,
              accessToken: response.accessToken,
              refreshToken: response.refreshToken,
              expiresAt: expiresAt,
            ),
          );
        } catch (e) {
          return ApiFailureResult(
            ApiFailure(message: 'Failed to decrypt server response: $e'),
          );
        }
      case ApiFailureResult(:final error):
        return ApiFailureResult(error);
    }
  }

  @override
  Future<ApiResult<ServerPublicKeyEntity>> getServerPublicKey() async {
    final result = await _remoteDataSource.getServerPublicKey();

    return result.map(
      success: (value) => ApiSuccess(
        ServerPublicKeyEntity(
          alg: value.data.alg,
          kty: value.data.kty,
          n: value.data.n,
          e: value.data.e,
        ),
      ),
      failure: (value) => ApiFailureResult(value.error),
    );
  }
}
