import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import '../../storage/auth_token_storage.dart';
import '../../storage/client_key_pair_storage.dart';
import '../../security/jwe_encryption_service.dart';
import '../../utils/constants/api_constants.dart';

/// A simple notifier that broadcasts token refresh events to listeners
/// (e.g. [AiAssistantBloc]) so they can re-authenticate the WebSocket
/// connection with the new access token without a full teardown.
///
/// Uses a broadcast [StreamController] so multiple listeners can subscribe
/// and the controller stays open across multiple refresh cycles.
class TokenRefreshNotifier {
  final StreamController<void> _controller = StreamController<void>.broadcast();

  /// A stream that emits `null` whenever the access token has been
  /// refreshed. Subscribe to this to trigger re-authentication of
  /// long-lived connections (e.g. WebSocket).
  Stream<void> get onTokenRefreshed => _controller.stream;

  /// Called by [TokenRefreshService] after a successful refresh.
  void notifyRefreshed() {
    _controller.add(null);
  }

  /// Closes the stream controller. Call on app shutdown / logout.
  void dispose() {
    _controller.close();
  }
}

/// Result of a token refresh attempt.
///
/// Either a successful refresh with the new access token, or a failure with
/// a [TokenRefreshException] describing why the refresh failed.
sealed class TokenRefreshResult {
  const TokenRefreshResult();
}

class TokenRefreshSuccess extends TokenRefreshResult {
  const TokenRefreshSuccess(this.accessToken);

  /// The new access token, also persisted to secure storage.
  final String accessToken;
}

class TokenRefreshFailure extends TokenRefreshResult {
  const TokenRefreshFailure(this.error);

  final TokenRefreshException error;
}

/// Centralised, thread-safe token refresh service.
///
/// This is the **single source of truth** for refreshing the access token.
/// Both the proactive refresh (triggered by [AuthInterceptor] before a
/// request when the token is about to expire) and the reactive refresh
/// (triggered by [TokenRefreshInterceptor] on a 401 response) go through
/// this service, so concurrent refresh attempts are coalesced into a single
/// network call.
///
/// Responsibilities:
/// - Call `POST /auth/refresh` with the stored refresh token and client
///   public key.
/// - Decrypt the JWE-encrypted response using the client's private key.
/// - Persist the new access token, refresh token, e2e key and expiry to
///   secure storage, replacing the previous values.
/// - Notify [TokenRefreshNotifier] so long-lived connections (WebSocket)
///   can re-authenticate.
/// - Coalesce concurrent refresh attempts via a [Completer]-based lock so
///   only one network call is made even when multiple requests race.
class TokenRefreshService {
  TokenRefreshService({
    required AuthTokenStorage tokenStorage,
    required ClientKeyPairStorage clientKeyPairStorage,
    required JweEncryptionService jweEncryptionService,
    required TokenRefreshNotifier refreshNotifier,
  }) : _tokenStorage = tokenStorage,
       _clientKeyPairStorage = clientKeyPairStorage,
       _jweEncryptionService = jweEncryptionService,
       _refreshNotifier = refreshNotifier;

  final AuthTokenStorage _tokenStorage;
  final ClientKeyPairStorage _clientKeyPairStorage;
  final JweEncryptionService _jweEncryptionService;
  final TokenRefreshNotifier _refreshNotifier;

  /// Guards against concurrent refresh attempts. When non-null, a refresh
  /// is in flight and callers should await [_inFlightRefresh] instead of
  /// starting a new one.
  Future<TokenRefreshResult>? _inFlightRefresh;

  /// Refreshes the access token if one is not already in flight.
  ///
  /// Concurrent callers receive the same [Future] — only one network call
  /// is made. The returned [TokenRefreshResult] indicates whether the
  /// refresh succeeded (with the new access token) or failed (with a
  /// [TokenRefreshException]).
  Future<TokenRefreshResult> refreshIfNeeded() {
    // If a refresh is already in flight, reuse it.
    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing;
    }

    final completer = Completer<TokenRefreshResult>();
    _inFlightRefresh = completer.future;

    _performRefresh()
        .then((result) {
          completer.complete(result);
          _inFlightRefresh = null;
        })
        .catchError((Object error) {
          final failure = TokenRefreshFailure(
            error is TokenRefreshException
                ? error
                : TokenRefreshException('Unexpected refresh error: $error'),
          );
          completer.complete(failure);
          _inFlightRefresh = null;
        });

    return completer.future;
  }

  /// Calls `POST /auth/refresh`, persists the new tokens, and notifies
  /// listeners.
  ///
  /// Uses a bare [Dio] instance (no interceptors) so the refresh call does
  /// not go through the shared interceptor chain (avoiding infinite refresh
  /// loops).
  Future<TokenRefreshResult> _performRefresh() async {
    try {
      // ── 1. Read stored credentials ──────────────────────────────────
      final oldRefreshToken = await _tokenStorage.readRefreshToken();
      if (oldRefreshToken == null || oldRefreshToken.isEmpty) {
        throw const TokenRefreshException('No refresh token available.');
      }

      final keyPair = await _clientKeyPairStorage.read();
      if (keyPair == null) {
        throw const TokenRefreshException('No client key pair available.');
      }

      // ── 2. Create a bare Dio for the refresh call (no interceptors) ─
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseUrl,
          connectTimeout: ApiConstants.connectTimeout,
          receiveTimeout: ApiConstants.receiveTimeout,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      // ── 3. Debug: log the refresh request ───────────────────────────
      // ignore: avoid_print
      print('─── TOKEN REFRESH REQUEST ──────────────────────────');
      // ignore: avoid_print
      print('POST ${ApiConstants.baseUrl}${ApiConstants.refreshToken}');
      // ignore: avoid_print
      print('Headers: {Authorization: Bearer $oldRefreshToken}');
      // ignore: avoid_print
      print('Client public key (JWK): ${keyPair.publicJwk}');
      // ignore: avoid_print
      print('───────────────────────────────────────────────────');

      // ── 4. Call the refresh endpoint ────────────────────────────────
      final response = await refreshDio.post(
        ApiConstants.refreshToken,
        data: {'client_public_key': keyPair.publicJwk},
        options: Options(headers: {'Authorization': 'Bearer $oldRefreshToken'}),
      );

      // ── 5. Debug: log the refresh response ──────────────────────────
      // ignore: avoid_print
      print('─── TOKEN REFRESH RESPONSE ─────────────────────────');
      // ignore: avoid_print
      print('${response.statusCode} ${ApiConstants.refreshToken}');
      // ignore: avoid_print
      print('Body: ${response.data}');
      // ignore: avoid_print
      print('───────────────────────────────────────────────────');

      // ── 6. Parse the response ───────────────────────────────────────
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const TokenRefreshException(
          'Unexpected refresh response format.',
        );
      }

      final encryptedPayload = _extractEncryptedPayload(data);
      if (encryptedPayload == null) {
        throw const TokenRefreshException(
          'Refresh response missing encrypted_payload.',
        );
      }

      // ── 7. Decrypt the JWE response ─────────────────────────────────
      final decryptedJson = await _jweEncryptionService.decrypt(
        jwe: encryptedPayload,
        clientPrivateKeyJwk: keyPair.fullJwk,
      );

      // ignore: avoid_print
      print('─── TOKEN REFRESH DECRYPTED ───────────────────────');
      // ignore: avoid_print
      print(jsonEncode(decryptedJson));
      // ignore: avoid_print
      print('───────────────────────────────────────────────────');

      final newAccessToken = decryptedJson['access_token'] as String?;
      final newRefreshToken = decryptedJson['refresh_token'] as String?;

      if (newAccessToken == null ||
          newAccessToken.isEmpty ||
          newRefreshToken == null ||
          newRefreshToken.isEmpty) {
        throw const TokenRefreshException(
          'Decrypted refresh response missing tokens.',
        );
      }

      // ── 8. Persist new tokens and e2e key ───────────────────────────
      // Prefer the absolute `expires_at` (ISO 8601) when the backend
      // provides it. Fall back to `expires_in` (in **minutes**) and
      // finally to the 15-minute default.
      final expiresAtRaw = decryptedJson['expires_at'] as String?;
      final expiresAt = expiresAtRaw != null
          ? DateTime.tryParse(expiresAtRaw)
          : null;

      final effectiveExpiry =
          expiresAt ??
          (() {
            final expiresIn = decryptedJson['expires_in'] as int?;
            return expiresIn != null
                ? DateTime.now().add(Duration(minutes: expiresIn))
                : null;
          })() ??
          DateTime.now().add(AuthTokenStorage.defaultTokenLifetime);

      await _tokenStorage.saveTokens(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
        expiresAt: effectiveExpiry,
      );

      final newE2eKey = decryptedJson['e2e_key'] as String?;
      if (newE2eKey != null && newE2eKey.isNotEmpty) {
        final oldE2eKey = await _tokenStorage.readE2eKey();
        await _tokenStorage.saveE2eKey(newE2eKey);
        // ignore: avoid_print
        print('─── E2E KEY ROTATION ──────────────────────────────');
        // ignore: avoid_print
        print(
          'Previous e2e key present: '
          '${oldE2eKey != null && oldE2eKey.isNotEmpty}',
        );
        // ignore: avoid_print
        print('E2e key changed: ${oldE2eKey != newE2eKey}');
        // ignore: avoid_print
        print('New e2e key persisted to secure storage.');
        // ignore: avoid_print
        print('───────────────────────────────────────────────────');
      }

      // ── 9. Notify listeners (e.g. WebSocket re-auth) ────────────────
      _refreshNotifier.notifyRefreshed();

      return TokenRefreshSuccess(newAccessToken);
    } on TokenRefreshException catch (e) {
      // Refresh failed in a controlled way — clear tokens.
      // ignore: avoid_print
      print('─── TOKEN REFRESH FAILED ──────────────────────────');
      // ignore: avoid_print
      print('Reason: ${e.message}');
      // ignore: avoid_print
      print('───────────────────────────────────────────────────');
      await _tokenStorage.clearTokens();
      return TokenRefreshFailure(e);
    } catch (e) {
      // ignore: avoid_print
      print('─── TOKEN REFRESH ERROR ────────────────────────────');
      // ignore: avoid_print
      print('Error: $e');
      // ignore: avoid_print
      print('───────────────────────────────────────────────────');
      return TokenRefreshFailure(TokenRefreshException('Refresh failed: $e'));
    }
  }

  /// Extracts the `encrypted_payload` JWE string from the refresh response
  /// envelope.
  String? _extractEncryptedPayload(Map<String, dynamic> data) {
    final nested = data['data'];
    if (nested is Map<String, dynamic>) {
      final payload = nested['encrypted_payload'];
      if (payload is String && payload.isNotEmpty) return payload;
    }
    final flat = data['encrypted_payload'];
    if (flat is String && flat.isNotEmpty) return flat;
    return null;
  }
}

/// Thrown when the token refresh flow itself fails in a controlled way
/// (missing credentials, invalid response, etc.).
class TokenRefreshException implements Exception {
  const TokenRefreshException(this.message);

  final String message;

  @override
  String toString() => 'TokenRefreshException: $message';
}
