import 'package:dio/dio.dart';
import '../../storage/auth_token_storage.dart';
import '../../utils/constants/api_constants.dart';
import '../services/token_refresh_service.dart';

/// Interceptor that transparently refreshes an expired access token.
///
/// **Reactive safety net for the proactive refresh in [AuthInterceptor].**
/// [AuthInterceptor] already refreshes proactively when `expires_at` has
/// passed, so under normal operation a request never goes out with an expired
/// token and this interceptor is rarely triggered. It exists to cover the
/// narrow race where the token was still valid when the request was sent but
/// expired (or was invalidated server-side) while in flight.
///
/// **Critical guard:** On a 401 this interceptor re-checks `expires_at` and
/// only triggers a refresh when the access token is *actually expired*. If
/// the token is still valid per `expires_at`, the 401 is passed through
/// unchanged — refreshing a still-valid token would not fix a 401 caused by
/// something else (e.g. the chat backend not yet recognising a freshly issued
/// token, a permission issue, or a different validation rule on a separate
/// service). This is what prevents the spurious `/auth/refresh` call right
/// after login when the app hits `/chatbots` and the WebSocket handshake.
///
/// When a refresh *is* warranted, this interceptor queues the failing request,
/// delegates the refresh to [TokenRefreshService] (which coalesces concurrent
/// refresh attempts into a single network call), and retries all queued
/// requests with the fresh access token.
///
/// A separate bare [Dio] instance is used internally by [TokenRefreshService]
/// for the refresh call so that it does **not** go through the shared
/// interceptor chain (avoiding infinite refresh loops).
///
/// **Position in the interceptor chain:** Must be the **first** interceptor so
/// it can catch 401 responses before they reach [ErrorInterceptor].
class TokenRefreshInterceptor extends Interceptor {
  TokenRefreshInterceptor({
    required Dio dio,
    required TokenRefreshService refreshService,
    required AuthTokenStorage tokenStorage,
  }) : _dio = dio,
       _refreshService = refreshService,
       _tokenStorage = tokenStorage;

  /// The shared [Dio] instance, used to retry queued requests via [Dio.fetch]
  /// (which bypasses interceptors).
  final Dio _dio;

  final TokenRefreshService _refreshService;
  final AuthTokenStorage _tokenStorage;

  /// Requests that arrived while a refresh was in flight.
  final List<_QueuedRequest> _requestQueue = [];

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // Only intercept 401 responses.
    if (err.response?.statusCode != 401) {
      handler.next(err);
      return;
    }

    // Never try to refresh the refresh endpoint itself — if that returns 401
    // the refresh token is also expired and we must force a re-login.
    if (err.requestOptions.path == ApiConstants.refreshToken) {
      handler.next(err);
      return;
    }

    // ── Guard: only refresh when the access token is actually expired per
    //    `expires_at`. If the token is still valid, a 401 means something
    //    else is wrong (e.g. the chat backend hasn't recognised the token
    //    yet, or a permission issue). Refreshing a valid token won't help,
    //    so pass the 401 through unchanged. This is the fix for the spurious
    //    `/auth/refresh` call that fired right after login.
    _maybeRefresh(err, handler);
  }

  Future<void> _maybeRefresh(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isExpired = await _tokenStorage.isAccessTokenExpired();
    if (!isExpired) {
      // Token still valid per `expires_at` — do NOT refresh. Surface the 401
      // so the caller can react (e.g. show an error, retry later).
      handler.next(err);
      return;
    }

    // Token is genuinely expired — queue this request and trigger a refresh.
    _requestQueue.add(_QueuedRequest(options: err.requestOptions, handler: handler));

    _refreshService.refreshIfNeeded().then((result) async {
      switch (result) {
        case TokenRefreshSuccess(:final accessToken):
          await _retryQueuedRequests(accessToken);
        case TokenRefreshFailure():
          _rejectAllQueued(
            DioException(
              requestOptions: RequestOptions(path: ApiConstants.refreshToken),
              type: DioExceptionType.badResponse,
              response: Response(
                requestOptions: RequestOptions(path: ApiConstants.refreshToken),
                statusCode: 401,
              ),
              message: 'Session expired. Please sign in again.',
            ),
          );
      }
    });
  }

  /// Re-dispatches every queued request with [newAccessToken] via
  /// [Dio.fetch], which bypasses the interceptor chain.
  Future<void> _retryQueuedRequests(String newAccessToken) async {
    final queue = List<_QueuedRequest>.from(_requestQueue);
    _requestQueue.clear();

    for (final queued in queue) {
      try {
        queued.options.headers['Authorization'] = 'Bearer $newAccessToken';
        final response = await _dio.fetch(queued.options);
        queued.handler.resolve(response);
      } catch (e) {
        if (e is DioException) {
          queued.handler.next(e);
        } else {
          queued.handler.reject(
            DioException(
              requestOptions: queued.options,
              error: e,
              message: 'Request retry failed.',
            ),
          );
        }
      }
    }
  }

  /// Rejects every queued request with [error].
  void _rejectAllQueued(DioException error) {
    final queue = List<_QueuedRequest>.from(_requestQueue);
    _requestQueue.clear();

    for (final queued in queue) {
      queued.handler.next(
        DioException(
          requestOptions: queued.options,
          error: error,
          message: error.message,
          type: error.type,
          response: error.response,
        ),
      );
    }
  }
}

/// Holds a request that is waiting for a token refresh to complete.
class _QueuedRequest {
  _QueuedRequest({required this.options, required this.handler});

  final RequestOptions options;
  final ErrorInterceptorHandler handler;
}
