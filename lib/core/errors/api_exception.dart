import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.error,
    this.path,
    this.validationErrors = const {},
    this.retryAfterSeconds,
    this.isNetworkError = false,
    this.isTimeout = false,
  });

  final String message;
  final int? statusCode;
  final String? error;
  final String? path;
  final Map<String, String> validationErrors;
  final int? retryAfterSeconds;
  final bool isNetworkError;
  final bool isTimeout;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isRateLimited => statusCode == 429;
  bool get isServerError => statusCode != null && statusCode! >= 500;

  String get displayMessage {
    if (validationErrors.isNotEmpty) {
      return validationErrors.values.join('\n');
    }
    if (isRateLimited && retryAfterSeconds != null) {
      return '$message (Please retry in ${retryAfterSeconds}s)';
    }
    return message;
  }

  String? fieldError(String field) => validationErrors[field];

  factory ApiException.fromDioException(DioException err) {
    if (err.error is ApiException) {
      return err.error as ApiException;
    }

    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message:
              'Request timed out. Check that the backend server is running and reachable.',
          isTimeout: true,
          isNetworkError: true,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message: _connectionErrorMessage(),
          isNetworkError: true,
        );
      case DioExceptionType.cancel:
        return const ApiException(message: 'Request was cancelled.');
      case DioExceptionType.badCertificate:
        return const ApiException(
          message: 'SSL certificate verification failed.',
          isNetworkError: true,
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        final response = err.response;
        if (response == null) {
          return ApiException(
            message: err.message ?? 'Unexpected network error occurred.',
            isNetworkError: true,
          );
        }
        return ApiException.fromResponse(response);
    }
  }

  factory ApiException.fromResponse(Response<dynamic> response) {
    final status = response.statusCode;
    final retryHeader = response.headers.value('retry-after');
    final retryAfter =
        retryHeader != null ? int.tryParse(retryHeader.trim()) : null;

    final data = response.data;
    if (data is Map<String, dynamic>) {
      final rawValidation = data['validationErrors'];
      final validationMap = <String, String>{};
      if (rawValidation is Map) {
        for (final entry in rawValidation.entries) {
          validationMap[entry.key.toString()] = entry.value.toString();
        }
      }
      final msg = (data['message'] ?? data['error'] ?? _fallbackForStatus(status))
          .toString();
      return ApiException(
        message: msg,
        statusCode: status,
        error: data['error']?.toString(),
        path: data['path']?.toString(),
        validationErrors: validationMap,
        retryAfterSeconds: retryAfter,
      );
    }

    if (data is String && data.trim().isNotEmpty) {
      return ApiException(
        message: data.trim(),
        statusCode: status,
        retryAfterSeconds: retryAfter,
      );
    }

    return ApiException(
      message: _fallbackForStatus(status),
      statusCode: status,
      retryAfterSeconds: retryAfter,
    );
  }

  static String _connectionErrorMessage() {
    if (!kIsWeb) {
      return 'Cannot connect to KurlySaloon server. Tap Server Config to verify URL or check your network.';
    }
    final uri = Uri.base;
    final origin = (uri.scheme == 'http' || uri.scheme == 'https')
        ? '${uri.scheme}://${uri.authority}'
        : 'this web origin';
    return 'Cannot connect to KurlySaloon server from $origin. Ensure Spring Boot is running and CORS allows $origin (on local dev run with --web-port=5173 or --web-port=3000), or tap Server Config.';
  }

  static String _fallbackForStatus(int? status) {
    return switch (status) {
      400 => 'Invalid input. Please check your details.',
      401 => 'Your session has expired. Please sign in again.',
      403 => 'You do not have permission for this action.',
      404 => 'Requested item was not found.',
      409 => 'Conflict detected. The record may have changed or is currently active.',
      429 => 'Too many requests. Please slow down briefly.',
      500 || 502 || 503 => 'Server is temporarily unavailable. Please retry.',
      _ => 'Something went wrong (HTTP ${status ?? 'unknown'}).',
    };
  }

  @override
  String toString() => 'ApiException($statusCode): $displayMessage';
}
