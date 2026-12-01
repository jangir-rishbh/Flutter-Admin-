import 'package:dio/dio.dart';
import '../config/app_config.dart';
import 'api_adapter_stub.dart' if (dart.library.js_interop) 'api_adapter_web.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  ApiException(this.message, {this.statusCode, this.code});

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  late final Dio dio = _createDio();

  String? _accessToken;
  int? _adminUserId;
  Future<String?> Function()? onRefreshToken;
  void Function()? onUnauthorized;

  void setAuthCredentials({String? accessToken, int? adminUserId}) {
    _accessToken = accessToken;
    _adminUserId = adminUserId;
  }

  Dio _createDio() {
    final client = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'x-app-client': 'admin',
        },
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    configureDioAdapter(client);

    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers['x-app-client'] = 'admin';
          if (_accessToken != null && _accessToken!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_accessToken';
          }
          if (_adminUserId != null) {
            options.headers['x-admin-user-id'] = _adminUserId.toString();
          }
          handler.next(options);
        },
        onResponse: (response, handler) async {
          final statusCode = response.statusCode ?? 200;
          final isAuthEndpoint = response.requestOptions.path.contains('/auth/login') ||
              response.requestOptions.path.contains('/auth/refresh');

          if (statusCode == 401 && !isAuthEndpoint && response.requestOptions.extra['_retried'] != true) {
            if (onRefreshToken != null) {
              final newToken = await onRefreshToken!();
              if (newToken != null && newToken.isNotEmpty) {
                response.requestOptions.extra['_retried'] = true;
                response.requestOptions.headers['Authorization'] = 'Bearer $newToken';
                final retryRes = await client.fetch(response.requestOptions);
                return handler.resolve(retryRes);
              }
            }
            onUnauthorized?.call();
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (error.type == DioExceptionType.connectionError ||
              error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout) {
            final msg = AppConfig.isLocalEnvironment
                ? 'Local Django server (port 8000) connect nahi ho raha — server start karein aur Retry karein.'
                : 'Server se connection nahi ho pa raha. Network check karein.';
            return handler.reject(
              DioException(
                requestOptions: error.requestOptions,
                type: error.type,
                message: msg,
              ),
            );
          }
          handler.next(error);
        },
      ),
    );
    return client;
  }

  static String readableError(Object e) {
    if (e is ApiException) return e.message;
    if (e is DioException) {
      return (e.message ?? e.error?.toString() ?? 'Network request failed').trim();
    }
    return e.toString();
  }

  static Map<String, dynamic> unwrapMap(Response res) {
    final data = res.data;
    if (data is Map<String, dynamic>) {
      final statusCode = res.statusCode ?? 200;
      if (statusCode >= 400 || data['success'] == false) {
        final msg = (data['message'] ?? data['error'] ?? 'Request failed ($statusCode)').toString();
        throw ApiException(msg, statusCode: statusCode, code: data['code']?.toString());
      }
      return data;
    }
    throw ApiException('Server error (${res.statusCode ?? 500})', statusCode: res.statusCode);
  }
}
