import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';

class DioClient {
  DioClient._() {
    _dio = Dio(
      BaseOptions(
        baseUrl: apiBaseUrl,
        connectTimeout: Duration(seconds: apiTimeoutSeconds),
        receiveTimeout: Duration(seconds: apiTimeoutSeconds),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          ...apiExtraHeaders,
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Add ngrok bypass headers to every request
          options.headers.addAll(apiExtraHeaders);

          if (!_isPublicPath(options.path)) {
            final token = await _storage.read(key: 'access');
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401 &&
              !_isPublicPath(error.requestOptions.path)) {
            final refreshed = await _tryRefresh();
            if (refreshed) {
              final opts = error.requestOptions;
              final token = await _storage.read(key: 'access');
              opts.headers['Authorization'] = 'Bearer $token';
              try {
                final response = await _dio.fetch(opts);
                return handler.resolve(response);
              } catch (e) {
                return handler.next(error);
              }
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  static final DioClient instance = DioClient._();

  late final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Dio get dio => _dio;

  bool _isPublicPath(String path) {
    return path.contains('/auth/login/') ||
        path.contains('/auth/register/') ||
        path.contains('/auth/refresh/');
  }

  Future<void> saveTokens(String access, String refresh) async {
    await _storage.write(key: 'access', value: access);
    await _storage.write(key: 'refresh', value: refresh);
  }

  Future<String?> getAccessToken() => _storage.read(key: 'access');

  Future<bool> hasSession() async {
    final token = await _storage.read(key: 'access');
    return token != null && token.isNotEmpty;
  }

  Future<void> clearTokens() async {
    await _storage.delete(key: 'access');
    await _storage.delete(key: 'refresh');
  }

  Future<bool> _tryRefresh() async {
    final refresh = await _storage.read(key: 'refresh');
    if (refresh == null) return false;
    try {
      final response = await Dio().post(
        '$apiBaseUrl/auth/refresh/',
        data: {'refresh': refresh},
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            ...apiExtraHeaders,
          },
        ),
      );
      final access = response.data['access'] as String?;
      if (access != null) {
        await _storage.write(key: 'access', value: access);
        return true;
      }
    } catch (_) {}
    return false;
  }
}
