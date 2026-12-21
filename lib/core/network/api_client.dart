import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_constants.dart';
import '../services/secure_storage_service.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient({Dio? dio}) {
    if (dio != null) {
      return ApiClient._withDio(dio);
    }
    return _instance;
  }

  late final Dio dio;
  String? _cachedToken;
  bool _isHandling401 = false;

  /// Global callback triggered on 401 unauthorized to navigate to login and clear state (S9)
  VoidCallback? onSessionExpired;

  void setAuthToken(String? token) {
    _cachedToken = token;
  }

  void clearAuthToken() {
    _cachedToken = null;
  }

  ApiClient._withDio(this.dio);

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Request & Auth Token Interceptor (S2, S9, S3)
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.extra['_skipAuth'] != true) {
            try {
              _cachedToken ??= await SecureStorageService().getAuthToken();
            } catch (_) {
              // SecureStorage may not be available in unit test environments
            }
            if (_cachedToken != null && _cachedToken!.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $_cachedToken';
            }
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          // Handle 401 unauthorized (S9)
          if (error.response?.statusCode == 401) {
            final path = error.requestOptions.path;
            final isAuthEndpoint = path.contains(ApiConstants.login) ||
                path.contains(ApiConstants.register) ||
                path.contains(ApiConstants.forgotPassword) ||
                path.contains(ApiConstants.resetPassword) ||
                path.contains(ApiConstants.changePassword);

            if (!isAuthEndpoint && !_isHandling401) {
              _isHandling401 = true;
              _cachedToken = null;
              await SecureStorageService().clearAuthToken();

              if (onSessionExpired != null) {
                onSessionExpired!();
              }

              Future.delayed(const Duration(seconds: 3), () {
                _isHandling401 = false;
              });
            }
            return handler.next(error);
          }

          // Safe GET retry once after 800 ms on transient network/5xx gateway failures (S3)
          final req = error.requestOptions;
          final isGet = req.method.toUpperCase() == 'GET';
          final alreadyRetried = req.extra['_retried'] == true;
          final skipRetry = req.extra['_skipRetry'] == true;
          final status = error.response?.statusCode;
          final isRetryable = error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout ||
              error.type == DioExceptionType.connectionError ||
              status == 502 ||
              status == 503 ||
              status == 504;

          if (isGet && !alreadyRetried && !skipRetry && isRetryable) {
            req.extra['_retried'] = true;
            await Future<void>.delayed(const Duration(milliseconds: 800));
            try {
              final response = await dio.fetch(req);
              return handler.resolve(response);
            } catch (retryError) {
              if (retryError is DioException) {
                return handler.next(retryError);
              }
            }
          }

          return handler.next(error);
        },
      ),
    );
  }

  /// Sends a lightweight public warm-up ping to wake serverless instances and DB early (S3).
  Future<void> warmUp() async {
    try {
      await dio.get(
        ApiConstants.warmup,
        options: Options(
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
          extra: const {'_skipAuth': true, '_skipRetry': true},
        ),
      );
    } catch (_) {}
  }

  // GET
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.get(path, queryParameters: queryParameters, options: options);
  }

  // POST
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.post(path, data: data, queryParameters: queryParameters, options: options);
  }

  // PUT
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.put(path, data: data, queryParameters: queryParameters, options: options);
  }

  // DELETE
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await dio.delete(path, data: data, queryParameters: queryParameters, options: options);
  }
}
