import 'package:dio/dio.dart';

import 'constants.dart';
import 'secure_storage.dart';

/// Single Dio instance for the whole app. The auth header is attached per
/// request straight from secure storage (not from in-memory state), so a
/// freshly-restored app (after a cold start) still sends an authenticated
/// first request without waiting for AuthState to rehydrate first.
class ApiClient {
  ApiClient()
      : dio = Dio(
          BaseOptions(
            baseUrl: ApiConfig.baseUrl,
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 20),
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await SecureStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio dio;
}

/// Thrown by the API-calling helpers below with a message that is already
/// safe/useful to show the user (server validation errors, or a generic
/// network-failure message).
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Turns a DioException into an ApiException with a readable message —
/// the API's Result/Result<T> failures usually come back as a plain string
/// or a JSON object with an "errors"/"title" field depending on the action,
/// so this tries a few common shapes before falling back to a generic one.
ApiException toApiException(DioException e) {
  if (e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.connectionError) {
    return ApiException(
      'Could not reach the server. Check your internet connection and try again.',
    );
  }
  final status = e.response?.statusCode;
  if (status == 401)
    return ApiException(
      'Your session has expired. Please log in again.',
      statusCode: 401,
    );
  if (status == 403)
    return ApiException(
      'You do not have permission to do this.',
      statusCode: 403,
    );
  if (status == 404) {
    return ApiException(
      'API route not found: ${e.requestOptions.method} ${e.requestOptions.path}. Verify this endpoint in the Swagger contract.',
      statusCode: 404,
    );
  }

  final data = e.response?.data;
  if (data is Map) {
    if (data['errors'] is List && (data['errors'] as List).isNotEmpty) {
      return ApiException(
        (data['errors'] as List).join(', '),
        statusCode: status,
      );
    }
    if (data['title'] is String)
      return ApiException(data['title'] as String, statusCode: status);
  }
  if (data is String && data.isNotEmpty)
    return ApiException(data, statusCode: status);

  return ApiException(
    'Something went wrong (HTTP ${status ?? '?'}). Please try again.',
    statusCode: status,
  );
}
