import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keys used to persist authentication tokens.
abstract final class _AuthTokenKeys {
  const _AuthTokenKeys._();

  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String e2eKey = 'e2e_key';
  static const String tokenExpiry = 'token_expiry';
}

/// Persistent storage for authentication tokens.
///
/// Uses [FlutterSecureStorage] so tokens are encrypted at rest.
class AuthTokenStorage {
  const AuthTokenStorage(this._storage);

  final FlutterSecureStorage _storage;

  /// Default access token lifetime used when the backend does not provide an
  /// explicit expiry. The interceptor will refresh after this window elapses.
  static const Duration defaultTokenLifetime = Duration(minutes: 15);

  /// Persists the access token and records its expiry time.
  ///
  /// If [expiresAt] is provided it is used directly; otherwise the expiry is
  /// set to `now + [defaultTokenLifetime]`.
  Future<void> saveAccessToken(String token, {DateTime? expiresAt}) async {
    final expiry = expiresAt ?? DateTime.now().add(defaultTokenLifetime);
    await Future.wait([
      _storage.write(key: _AuthTokenKeys.accessToken, value: token),
      _storage.write(
        key: _AuthTokenKeys.tokenExpiry,
        value: expiry.toIso8601String(),
      ),
    ]);
  }

  /// Persists the refresh token.
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _AuthTokenKeys.refreshToken, value: token);
  }

  /// Persists both tokens and their expiry in a single call.
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    DateTime? expiresAt,
  }) async {
    final expiry = expiresAt ?? DateTime.now().add(defaultTokenLifetime);
    await Future.wait([
      saveAccessToken(accessToken, expiresAt: expiry),
      saveRefreshToken(refreshToken),
    ]);
  }

  /// Persists the end-to-end encryption key returned by the backend.
  Future<void> saveE2eKey(String key) async {
    await _storage.write(key: _AuthTokenKeys.e2eKey, value: key);
  }

  /// Returns the stored access token, or `null` if none exists.
  Future<String?> readAccessToken() async {
    return _storage.read(key: _AuthTokenKeys.accessToken);
  }

  /// Returns the stored refresh token, or `null` if none exists.
  Future<String?> readRefreshToken() async {
    return _storage.read(key: _AuthTokenKeys.refreshToken);
  }

  /// Returns the stored e2e key, or `null` if none exists.
  Future<String?> readE2eKey() async {
    return _storage.read(key: _AuthTokenKeys.e2eKey);
  }

  /// Returns the stored token expiry time, or `null` if none exists.
  Future<DateTime?> readTokenExpiry() async {
    final raw = await _storage.read(key: _AuthTokenKeys.tokenExpiry);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  /// Returns `true` when the access token is expired (or has no recorded
  /// expiry), meaning a refresh should be attempted before the next API call.
  ///
  /// Expiry is determined **solely** from the stored `expires_at`: the token
  /// is considered expired the moment `now >= expires_at`, with no safety
  /// buffer. This is the single source of truth used by [AuthInterceptor]
  /// (proactive refresh before a request) and [TokenRefreshInterceptor]
  /// (guard on a 401 response).
  Future<bool> isAccessTokenExpired() async {
    final expiry = await readTokenExpiry();
    if (expiry == null) return true; // No expiry recorded → treat as expired
    return DateTime.now().isAfter(expiry) || DateTime.now().isAtSameMomentAs(expiry);
  }

  /// Updates the token expiry after a successful refresh.
  Future<void> saveTokenExpiry(DateTime expiry) async {
    await _storage.write(
      key: _AuthTokenKeys.tokenExpiry,
      value: expiry.toIso8601String(),
    );
  }

  /// Deletes all stored tokens. Call this on sign-out.
  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: _AuthTokenKeys.accessToken),
      _storage.delete(key: _AuthTokenKeys.refreshToken),
      _storage.delete(key: _AuthTokenKeys.e2eKey),
      _storage.delete(key: _AuthTokenKeys.tokenExpiry),
    ]);
  }
}
