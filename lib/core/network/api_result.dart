import 'package:equatable/equatable.dart';

/// A generic result type for API operations.
///
/// Use [ApiResult.success] when the operation completes successfully and
/// [ApiResult.failure] when it fails. This centralizes error handling across
/// all layers without throwing exceptions into the UI.
sealed class ApiResult<T> {
  const ApiResult();

  R when<R>({
    required R Function(T data) success,
    required R Function(ApiFailure error) failure,
  }) {
    if (this is ApiSuccess<T>) {
      return success((this as ApiSuccess<T>).data);
    } else if (this is ApiFailureResult<T>) {
      return failure((this as ApiFailureResult<T>).error);
    }
    throw StateError('Unknown ApiResult subtype: $this');
  }

  R map<R>({
    required R Function(ApiSuccess<T> value) success,
    required R Function(ApiFailureResult<T> value) failure,
  }) {
    if (this is ApiSuccess<T>) {
      return success(this as ApiSuccess<T>);
    } else if (this is ApiFailureResult<T>) {
      return failure(this as ApiFailureResult<T>);
    }
    throw StateError('Unknown ApiResult subtype: $this');
  }
}

final class ApiSuccess<T> extends ApiResult<T> {
  const ApiSuccess(this.data);

  final T data;
}

final class ApiFailureResult<T> extends ApiResult<T> {
  const ApiFailureResult(this.error);

  final ApiFailure error;
}

/// A structured failure model used throughout the app.
///
/// [type] maps to the backend's error type (e.g. "Not Found", "Bad Request").
/// [message] is a human-readable description.
/// [correlationId] can be used for support/debugging.
class ApiFailure extends Equatable {
  const ApiFailure({
    this.type,
    required this.message,
    this.correlationId,
    this.statusCode,
  });

  final String? type;
  final String message;
  final String? correlationId;
  final int? statusCode;

  @override
  List<Object?> get props => [type, message, correlationId, statusCode];
}
