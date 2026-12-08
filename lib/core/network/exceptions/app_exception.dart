/// Base exception for all application-specific errors.
///
/// Every custom exception should extend this class so that the central
/// error handler can convert them into a consistent [ApiFailure].
abstract class AppException implements Exception {
  const AppException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;
}

/// Thrown when the device has no connectivity.
class NetworkException extends AppException {
  const NetworkException({String message = 'No internet connection.'})
      : super(message);
}

/// Thrown when the server returns a non-success response.
class ServerException extends AppException {
  const ServerException({
    required String message,
    this.errorType,
    this.correlationId,
    int? statusCode,
  }) : super(message, statusCode: statusCode);

  final String? errorType;
  final String? correlationId;
}

/// Thrown when the response cannot be parsed.
class ParseException extends AppException {
  const ParseException({String message = 'Failed to parse response.'})
      : super(message);
}

/// Thrown when a request times out.
class TimeoutException extends AppException {
  const TimeoutException({String message = 'Request timed out.'})
      : super(message);
}

/// Thrown for any other unexpected errors.
class UnknownException extends AppException {
  const UnknownException({String message = 'Something went wrong.'})
      : super(message);
}
