import 'package:flutter/foundation.dart';

/// Конфигурация приложения: адреса API, таймауты и параметры синхронизации.
///
/// Значения можно переопределить при сборке через `--dart-define`, например:
/// ```
/// flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
/// ```
/// Кроме того, адрес сервера можно изменить в приложении (экран «Профиль») —
/// он сохраняется в защищённом хранилище и имеет приоритет над значением сборки.
class AppConfig {
  AppConfig._();

  /// Базовый URL API (включая префикс `/api/v1`).
  ///
  /// По умолчанию используется `10.0.2.2` — адрес хост-машины из Android-эмулятора.
  /// Для физического устройства укажите IP компьютера в локальной сети.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  /// Действующий базовый URL: значение сборки, переопределяемое в приложении.
  ///
  /// Слушатели (например, `ApiClient`) обновляют `Dio.options.baseUrl` при
  /// изменении значения.
  static final ValueNotifier<String> baseUrl = ValueNotifier<String>(apiBaseUrl);

  /// Корень сервера без префикса `/api/v1` — для построения прямых ссылок.
  static String get serverOrigin {
    final uri = Uri.parse(baseUrl.value);
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.scheme}://${uri.host}$port';
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 60);

  /// Параметры офлайн-синхронизации (совпадают с дефолтными настройками backend).
  static const Duration syncInterval = Duration(minutes: 5);
  static const int syncBatchSize = 100;
  static const int syncMaxRetries = 3;
}
