import 'package:dio/dio.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;

  static ApiException fromDio(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;

    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is Map) {
        final inner = detail['detail'];
        if (inner is String && inner.isNotEmpty) {
          return ApiException(inner, statusCode: status);
        }
        final parts = <String>[];
        detail.forEach((key, value) {
          if (key == 'detail' && value is String) {
            return;
          }
          if (value is List && value.isNotEmpty) {
            parts.add('${_fieldLabel(key.toString())}: ${value.first}');
          } else if (value != null) {
            parts.add('${_fieldLabel(key.toString())}: $value');
          }
        });
        if (parts.isNotEmpty) {
          return ApiException(parts.join('\n'), statusCode: status);
        }
      }
      if (detail is String && detail.isNotEmpty) {
        return ApiException(detail, statusCode: status);
      }
      if (data['error'] == true && detail != null) {
        return ApiException(detail.toString(), statusCode: status);
      }
    }

    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
        return ApiException(
          'Cannot reach the server at ${error.requestOptions.baseUrl}. '
          'Start Django with: python manage.py runserver',
          statusCode: status,
        );
      case DioExceptionType.receiveTimeout:
        return ApiException('Request timed out.', statusCode: status);
      default:
        break;
    }

    return ApiException(
      error.message ?? 'Request failed',
      statusCode: status,
    );
  }

  static String _fieldLabel(String key) {
    switch (key) {
      case 'email':
        return 'Email';
      case 'password':
        return 'Password';
      case 'first_name':
        return 'First name';
      case 'last_name':
        return 'Last name';
      case 'role':
        return 'Role';
      case 'code':
        return 'Class code';
      default:
        return key.replaceAll('_', ' ');
    }
  }
}
