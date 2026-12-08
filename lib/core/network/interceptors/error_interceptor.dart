import 'package:dio/dio.dart';
import '../exceptions/app_exception.dart';

/// Central interceptor that converts Dio errors into domain exceptions.
///
/// This keeps error handling consistent for every API call in the app.
class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final exception = _mapDioError(err);
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: exception,
        message: exception.message,
      ),
    );
  }

  AppException _mapDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return TimeoutException(
          message: error.message ?? 'Request timed out. Please try again.',
        );
      case DioExceptionType.badCertificate:
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
      case DioExceptionType.transformTimeout:
        if (error.error.toString().contains('SocketException')) {
          return const NetworkException();
        }
        return UnknownException(
          message: error.message ?? 'Something went wrong.',
        );
      case DioExceptionType.badResponse:
        final response = error.response;
        final statusCode = response?.statusCode;
        final data = response?.data;

        if (data is Map<String, dynamic>) {
          final errorData = data['error'] as Map<String, dynamic>?;
          return ServerException(
            message: errorData?['message'] as String? ??
                _defaultMessageForStatus(statusCode),
            errorType: errorData?['type'] as String?,
            correlationId: errorData?['correlation_id'] as String?,
            statusCode: statusCode,
          );
        }

        return ServerException(
          message: _defaultMessageForStatus(statusCode),
          statusCode: statusCode,
        );
      case DioExceptionType.cancel:
        return UnknownException(
          message: error.message ?? 'Request was cancelled.',
        );
    }
  }

  String _defaultMessageForStatus(int? statusCode) {
    return switch (statusCode) {
      400 => 'Bad request.',
      401 => 'Unauthorized. Please sign in again.',
      403 => 'Access denied.',
      404 => 'Resource not found.',
      422 => 'Validation failed.',
      500 => 'Internal server error.',
      503 => 'Service unavailable.',
      _ => 'Something went wrong.',
    };
  }
}
