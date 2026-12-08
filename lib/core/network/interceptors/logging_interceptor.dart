import 'package:dio/dio.dart';

/// Logs outgoing requests and incoming responses for debugging.
///
/// Only the essential information is logged: request method, URI, headers
/// (including the Authorization header added by [AuthInterceptor]) and an
/// optional request body, followed by the response status, URI and an
/// optional response body. Safe to keep enabled in debug builds; disable in
/// release builds if desired.
class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // ignore: avoid_print
    print('─── REQUEST ───────────────────────────────────────');
    // ignore: avoid_print
    print('${options.method} ${options.uri}');
    // ignore: avoid_print
    print('Headers: ${options.headers}');
    if (options.data != null) {
      // ignore: avoid_print
      print('Body: ${options.data}');
    }
    // ignore: avoid_print
    print('───────────────────────────────────────────────────');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    // ignore: avoid_print
    print('─── RESPONSE ──────────────────────────────────────');
    // ignore: avoid_print
    print('${response.statusCode} ${response.requestOptions.uri}');
    if (response.data != null) {
      // ignore: avoid_print
      print('Body: ${response.data}');
    }
    // ignore: avoid_print
    print('───────────────────────────────────────────────────');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // ignore: avoid_print
    print('─── ERROR ──────────────────────────────────────────');
    // ignore: avoid_print
    print('${err.response?.statusCode} ${err.requestOptions.uri}');
    if (err.response?.data != null) {
      // ignore: avoid_print
      print('Body: ${err.response?.data}');
    }
    // ignore: avoid_print
    print('Message: ${err.message}');
    // ignore: avoid_print
    print('───────────────────────────────────────────────────');
    handler.next(err);
  }
}
