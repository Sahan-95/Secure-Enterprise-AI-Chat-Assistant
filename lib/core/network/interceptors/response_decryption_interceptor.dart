import 'dart:developer' as developer;

import 'package:dio/dio.dart';

import '../../security/e2e_decryption_service.dart';
import '../../storage/auth_token_storage.dart';
import '../exceptions/app_exception.dart';

/// Central interceptor that transparently decrypts encrypted API responses.
///
/// After successful login, the backend encrypts all REST API response bodies
/// as JWE compact serializations wrapped in `{"encrypted_payload": "<jwe>"}`.
/// This interceptor decrypts them using the stored e2e key so that downstream
/// interceptors (logging, error mapping) and Retrofit deserialization see the
/// plaintext JSON.
///
/// **Position in the interceptor chain:** Must run after [AuthInterceptor]
/// (which attaches the Bearer token) and before [LoggingInterceptor] /
/// [ErrorInterceptor] so they operate on the decrypted body.
///
/// Responses that do not contain a top-level `encrypted_payload` field (e.g.
/// pre-login auth endpoints, which use RSA JWE handled in the repository) are
/// passed through unchanged.
class ResponseDecryptionInterceptor extends Interceptor {
  ResponseDecryptionInterceptor(this._tokenStorage, this._decryptionService);

  final AuthTokenStorage _tokenStorage;
  final E2eDecryptionService _decryptionService;

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    try {
      final decrypted = await _tryDecrypt(response.data);
      if (decrypted != null) {
        response.data = decrypted;
      }
      handler.next(response);
    } catch (e) {
      developer.log(
        'Failed to decrypt response body',
        name: 'ResponseDecryptionInterceptor',
        error: e,
      );
      handler.reject(
        DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: const ParseException(
            message: 'Failed to decrypt server response.',
          ),
          message: 'Failed to decrypt server response.',
        ),
      );
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final response = err.response;
    if (response != null) {
      try {
        final decrypted = await _tryDecrypt(response.data);
        if (decrypted != null) {
          response.data = decrypted;
        }
      } catch (e) {
        developer.log(
          'Failed to decrypt error response body',
          name: 'ResponseDecryptionInterceptor',
          error: e,
        );
      }
    }
    handler.next(err);
  }

  /// Attempts to decrypt [body] if it is a Map containing
  /// `encrypted_payload`.
  ///
  /// Returns the decrypted JSON map, or `null` when decryption is not needed:
  /// - [body] is not a `Map<String, dynamic>`.
  /// - [body] does not contain `encrypted_payload` (non-encrypted response).
  /// - No e2e key is stored (pre-login auth endpoints handle their own
  ///   decryption in the repository).
  Future<Map<String, dynamic>?> _tryDecrypt(dynamic body) async {
    if (body is! Map<String, dynamic>) return null;
    if (!body.containsKey('encrypted_payload')) return null;

    final encryptedPayload = body['encrypted_payload'];
    if (encryptedPayload is! String || encryptedPayload.isEmpty) return null;

    final e2eKey = await _tokenStorage.readE2eKey();
    if (e2eKey == null || e2eKey.isEmpty) {
      developer.log(
        'Response contains encrypted_payload but no e2e key is stored. '
        'Passing through unchanged.',
        name: 'ResponseDecryptionInterceptor',
      );
      return null;
    }

    return _decryptionService.decrypt(
      encryptedPayload: encryptedPayload,
      e2eKey: e2eKey,
    );
  }
}
