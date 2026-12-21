import 'dart:async';
import 'dart:io';

/// Typed REST error categories defined in `docs/CONTRACT.md` §6.4.
enum ApiErrorType {
  network,
  unauthorized,
  forbidden,
  notFound,
  validation,
  server,
  unknown,
}

/// Typed exception thrown by [ApiClient] for network and HTTP failures.
class ApiException implements Exception {
  const ApiException({
    required this.type,
    required this.code,
    required this.message,
    this.statusCode,
    this.details,
  });

  final ApiErrorType type;
  final String code;
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? details;

  @override
  String toString() => 'ApiException($code: $message)';
}

/// Maps an HTTP status code and optional server error payload to [ApiException].
ApiException mapHttpStatusToApiException({
  required int statusCode,
  String? code,
  String? message,
  Map<String, dynamic>? details,
}) {
  final (type, defaultCode) = switch (statusCode) {
    401 => (ApiErrorType.unauthorized, 'UNAUTHORIZED'),
    403 => (ApiErrorType.forbidden, 'FORBIDDEN'),
    404 => (ApiErrorType.notFound, 'NOT_FOUND'),
    400 || 409 || 422 => (ApiErrorType.validation, 'VALIDATION_ERROR'),
    >= 500 && < 600 => (ApiErrorType.server, 'INTERNAL_ERROR'),
    _ => (ApiErrorType.unknown, 'UNKNOWN_ERROR'),
  };

  return ApiException(
    type: type,
    code: code ?? defaultCode,
    message: message ?? 'Request failed with status $statusCode.',
    statusCode: statusCode,
    details: details,
  );
}

/// Maps socket/timeout/client transport exceptions to [ApiException].
ApiException mapNetworkException(Object error) {
  if (error is ApiException) return error;
  if (error is SocketException || error is TimeoutException || error is HttpException) {
    return ApiException(
      type: ApiErrorType.network,
      code: 'NETWORK_ERROR',
      message: error.toString(),
    );
  }
  return ApiException(
    type: ApiErrorType.unknown,
    code: 'UNKNOWN_ERROR',
    message: error.toString(),
  );
}
