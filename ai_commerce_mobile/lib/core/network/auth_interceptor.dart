import 'dart:async';

import 'package:dio/dio.dart';

import '../storage/secure_storage_service.dart';

class AuthInterceptor extends Interceptor {
  final SecureStorageService storage;
  final FutureOr<void> Function()? onUnauthorized;

  AuthInterceptor({required this.storage, this.onUnauthorized});

  bool _requiresAuth(RequestOptions options) {
    return options.extra['requiresAuth'] == true;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers['Accept'] = 'application/json';
    options.headers['Content-Type'] = 'application/json';

    // Public requests must never carry an authentication token.
    if (!_requiresAuth(options)) {
      options.headers.remove('Authorization');
      return handler.next(options);
    }

    try {
      final token = await storage.getToken();

      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }

      return handler.next(options);
    } catch (error) {
      return handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          type: DioExceptionType.unknown,
        ),
      );
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final hasAuthorization =
        err.requestOptions.headers['Authorization'] != null;

    if (err.response?.statusCode == 401 &&
        _requiresAuth(err.requestOptions) &&
        hasAuthorization) {
      await onUnauthorized?.call();
    }

    return handler.next(err);
  }
}
