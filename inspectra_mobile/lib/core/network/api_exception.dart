import 'package:dio/dio.dart';

/// Ошибка обращения к API с человекочитаемым сообщением.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.isNetworkError = false});

  final String message;
  final int? statusCode;
  final bool isNetworkError;

  /// Построить исключение из ошибки Dio.
  factory ApiException.fromDio(DioException e) {
    final status = e.response?.statusCode;
    String message;

    final data = e.response?.data;
    if (data is Map && data['detail'] != null) {
      final detail = data['detail'];
      message = detail is String ? detail : detail.toString();
    } else if (status == 401) {
      message = 'Неверный логин или пароль';
    } else if (status == 403) {
      message = 'Доступ запрещён';
    } else if (status == 404) {
      message = 'Не найдено';
    } else if (status != null && status >= 500) {
      message = 'Ошибка сервера ($status)';
    } else {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          message = 'Превышено время ожидания ответа сервера';
          break;
        case DioExceptionType.connectionError:
          message = 'Нет соединения с сервером';
          break;
        default:
          message = e.message ?? 'Неизвестная ошибка';
      }
    }

    final isNetwork = e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout;

    return ApiException(message, statusCode: status, isNetworkError: isNetwork);
  }

  @override
  String toString() => message;
}
