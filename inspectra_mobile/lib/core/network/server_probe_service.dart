import 'dart:async';

import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// Автоопределение доступного сервера.
///
/// Приложение может подключаться только к адресам из фиксированного списка
/// [AppConfig.allowedServerUrls]. Сервис перебирает их по порядку и выбирает
/// первый, на котором отвечает health-эндпоинт; если ни один не отвечает —
/// приложение остаётся в офлайн-режиме (baseUrl не меняется).
class ServerProbeService {
  ServerProbeService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 4),
                receiveTimeout: const Duration(seconds: 4),
                sendTimeout: const Duration(seconds: 4),
              ),
            );

  final Dio _dio;

  /// Проверяет доступность адресов, выбирает первый живой и возвращает его
  /// полный base URL (с префиксом `/api/v1`). Если ни один не отвечает —
  /// возвращает `null`.
  Future<String?> findReachableServer() async {
    for (final url in AppConfig.allowedServerUrls) {
      if (await _isReachable(url)) {
        return url;
      }
    }
    return null;
  }

  /// Применяет найденный адрес к [AppConfig.baseUrl]. Возвращает выбранный
  /// адрес или `null`, если сервер недоступен (офлайн-режим).
  Future<String?> probe() async {
    final url = await findReachableServer();
    if (url != null) {
      AppConfig.baseUrl.value = url;
    }
    return url;
  }

  /// Пингует health-эндпоинт сервера по переданному base URL.
  Future<bool> _isReachable(String baseUrl) async {
    try {
      final origin = _originOf(baseUrl);
      final response = await _dio
          .getUri(
            Uri.parse('$origin/health'),
            options: Options(
              validateStatus: (s) => s != null && s >= 200 && s < 500,
            ),
          )
          .timeout(const Duration(seconds: 4));
      return response.statusCode != null && response.statusCode! < 500;
    } catch (_) {
      return false;
    }
  }

  String _originOf(String baseUrl) {
    final uri = Uri.parse(baseUrl);
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.scheme}://${uri.host}$port';
  }
}