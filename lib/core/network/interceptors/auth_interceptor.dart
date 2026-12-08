import 'package:dio/dio.dart';
import '../../storage/auth_token_storage.dart';
import '../../utils/constants/api_constants.dart';
import '../services/token_refresh_service.dart';

/// Attaches the stored access token to every outgoing request and proactively
/// refreshes it when it has expired (based solely on the stored `expires_at`).
///
/// **Refresh strategy (proactive, `expires_at`-driven):**
/// Before attaching the token, this interceptor reads the stored `expires_at`
/// and compares it to `DateTime.now()`. If the access token is expired, the
/// request is **paused** (not sent yet) and a refresh is delegated to
/// [TokenRefreshService]. Concurrent requests that arrive while the refresh
/// is in flight are also paused — they all wait for the single in-flight
/// refresh to complete, then resume with the fresh access token. This means
/// `/auth/refresh` is only ever called when the access token is genuinely
/// expired per `expires_at`, never reactively on an arbitrary 401 from a
/// still-valid token.
///
/// If no refresh token is available, the request proceeds without an
/// `Authorization` header (the backend will reject it and the caller can
/// surface a re-login prompt).
///
/// **Why no safety buffer?** The user explicitly requested that expiry be
/// determined *only* from `expires_at`. We therefore refresh the moment
/// `now >= expires_at`, with no提前 buffer. A request that starts while the
/// token still has a few seconds of life is allowed to go out with that
/// token; if it then returns 401, [TokenRefreshInterceptor] re-checks
/// `expires_at` and only refreshes if the token has since expired.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage, this._refreshService);

  final AuthTokenStorage _tokenStorage;
  final TokenRefreshService _refreshService;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      // The refresh endpoint must never be blocked on a refresh — it carries
      // the refresh token in its own Authorization header and is dispatched on
      // a bare Dio instance (no interceptors) anyway, but guard defensively.
      if (options.path == ApiConstants.refreshToken) {
        handler.next(options);
        return;
      }

      final token = await _tokenStorage.readAccessToken();

      // No access token at all — nothing to attach, let the request go out.
      if (token == null || token.isEmpty) {
        handler.next(options);
        return;
      }

      // Proactive refresh: if the access token is expired per `expires_at`,
      // refresh before sending this request. Concurrent callers naturally
      // wait on the same in-flight refresh (coalesced by TokenRefreshService).
      if (await _tokenStorage.isAccessTokenExpired()) {
        final refreshed = await _refreshService.refreshIfNeeded();
        final newToken = switch (refreshed) {
          TokenRefreshSuccess(:final accessToken) => accessToken,
          TokenRefreshFailure() => null,
        };

        if (newToken != null && newToken.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $newToken';
        }
        handler.next(options);
        return;
      }

      // Token is still valid per `expires_at` — attach it as-is.
      options.headers['Authorization'] = 'Bearer $token';
    } catch (_) {
      // Ignore storage/refresh failures — unauthenticated requests are still
      // allowed so the backend can return a proper 401.
    }

    handler.next(options);
  }
}
