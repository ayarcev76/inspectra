import 'package:flutter/foundation.dart';

/// Конфигурация приложения: адреса API, таймауты и параметры синхронизации.
///
/// Адрес сервера задаётся жёстким списком [allowedServerUrls] и определяется
/// автоматически (ServerProbeService). Ручной ввод в приложении не предусмотрен.
class AppConfig {
  AppConfig._();

  /// Жёстко заданный список адресов, по которым приложение может
  /// подключаться к серверу. Подключение выполняется только к этим адресам:
  /// приложение перебирает их по порядку и выбирает первый доступный;
  /// если ни один не отвечает — работает офлайн.
  static const List<String> allowedServerUrls = [
    'http://10.0.2.2:8000/api/v1',
    'http://192.168.0.112:8000/api/v1',
    'http://10.211.158.94:8000/api/v1',
  ];

  /// Действующий базовый URL в текущий момент.
  ///
  /// Устанавливается автоопределением из [allowedServerUrls] (с приоритетом
  /// сохранённого последнего рабочего адреса). Слушатели (например, `ApiClient`)
  /// обновляют `Dio.options.baseUrl` при изменении.
  static final ValueNotifier<String> baseUrl =
      ValueNotifier<String>(allowedServerUrls.first);

  /// Таймаут проверки одного адреса при прозвоне сервера.
  static const Duration probeTimeout = Duration(seconds: 2);

  /// Ключ хранилища последнего успешного base URL.
  static const String savedServerUrlKey = 'inspectra_server_base_url';

  /// Допускается ли подключение к указанному адресу.
  static bool isAllowedServerUrl(String url) =>
      allowedServerUrls.contains(url);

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
