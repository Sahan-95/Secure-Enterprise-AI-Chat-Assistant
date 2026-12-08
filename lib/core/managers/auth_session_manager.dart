import '../storage/auth_token_storage.dart';
import '../storage/client_key_pair_storage.dart';

/// Coordinates the user's authenticated session.
///
/// Provides a single source of truth for whether the user is currently
/// logged in, based on the presence of a persisted access token. This
/// keeps auto-login, logout and session-check logic in one place instead
/// of scattering secure-storage reads across the UI.
class AuthSessionManager {
  AuthSessionManager(this._tokenStorage, this._clientKeyPairStorage);

  final AuthTokenStorage _tokenStorage;
  final ClientKeyPairStorage _clientKeyPairStorage;

  /// Returns `true` when an access token is stored.
  ///
  /// A refresh token is also required for a fully healthy session; checking
  /// both avoids treating a partially-cleared session as logged in.
  Future<bool> isLoggedIn() async {
    final accessToken = await _tokenStorage.readAccessToken();
    final refreshToken = await _tokenStorage.readRefreshToken();
    return accessToken != null &&
        accessToken.isNotEmpty &&
        refreshToken != null &&
        refreshToken.isNotEmpty;
  }

  /// Clears all tokens and keys, ending the current session.
  ///
  /// The client keypair is also cleared so that a fresh one is generated on
  /// the next login attempt.
  Future<void> logout() async {
    await Future.wait([
      _tokenStorage.clearTokens(),
      _clientKeyPairStorage.clear(),
    ]);
  }
}
