import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';
import 'connectivity_service.dart';

/// Автоопределение доступного сервера.
///
/// Приложение может подключаться только к адресам из фиксированного списка
/// [AppConfig.allowedServerUrls]. Последний успешный адрес сохраняется в
/// защищённом хранилище и проверяется первым. Параллельные вызовы [probe]
/// объединяются; полный перебор адресов выполняется при старте, потере сервера
/// и восстановлении связи ([forceFullScan]).
class ServerProbeService {
  ServerProbeService({
    Dio? dio,
    FlutterSecureStorage? storage,
    Duration? timeout,
    ConnectivityService? connectivity,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _timeout = timeout ?? AppConfig.probeTimeout,
        _connectivity = connectivity,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: timeout ?? AppConfig.probeTimeout,
                receiveTimeout: timeout ?? AppConfig.probeTimeout,
                sendTimeout: timeout ?? AppConfig.probeTimeout,
              ),
            );

  final Dio _dio;
  final FlutterSecureStorage _storage;
  final Duration _timeout;
  final ConnectivityService? _connectivity;

  Future<String?>? _inFlight;
  String? _reachableUrl;
  String? _savedUrl;
  bool _savedUrlLoaded = false;

  /// Последний подтверждённый живой адрес сервера в рамках текущего запуска.
  String? get reachableUrl => _reachableUrl;

  /// Сбросить подтверждение доступности (например, при потере сети).
  void markUnreachable() {
    _reachableUrl = null;
    _connectivity?.markServerUnreachable();
  }

  /// Проверяет доступность адресов и возвращает живой base URL.
  ///
  /// [forceFullScan] заново проверяет адреса, даже если сервер ранее уже был
  /// подтверждён (используется при восстановлении связи).
  Future<String?> probe({bool forceFullScan = false}) {
    final existing = _inFlight;
    if (existing != null) return existing;
    late final Future<String?> future;
    future = _probeInternal(forceFullScan: forceFullScan).whenComplete(() {
      if (identical(_inFlight, future)) {
        _inFlight = null;
      }
    });
    _inFlight = future;
    return future;
  }

  /// Совместимый вариант: вернуть результат [probe].
  Future<String?> findReachableServer() => probe();

  Future<String?> _probeInternal({required bool forceFullScan}) async {
    final connectivity = _connectivity;
    if (connectivity != null && !connectivity.transportOnline) {
      _reachableUrl = null;
      connectivity.markServerUnreachable();
      return null;
    }

    await _loadSavedUrl();

    final known = _reachableUrl;
    if (!forceFullScan &&
        known != null &&
        AppConfig.isAllowedServerUrl(known) &&
        AppConfig.baseUrl.value == known) {
      connectivity?.markServerReachable();
      return known;
    }

    for (final url in _candidateUrls()) {
      if (await _isReachable(url)) {
        _reachableUrl = url;
        AppConfig.baseUrl.value = url;
        connectivity?.markServerReachable();
        await _saveUrl(url);
        return url;
      }
    }
    _reachableUrl = null;
    connectivity?.markServerUnreachable();
    return null;
  }

  /// Сохранённый/подтверждённый адрес проверяется первым, затем остальные из
  /// фиксированного списка. Дубликаты исключаются.
  List<String> _candidateUrls() {
    final candidates = <String>[];
    final preferred = _savedUrl ?? _reachableUrl ?? AppConfig.baseUrl.value;
    if (preferred.isNotEmpty &&
        AppConfig.isAllowedServerUrl(preferred) &&
        !candidates.contains(preferred)) {
      candidates.add(preferred);
    }
    for (final url in AppConfig.allowedServerUrls) {
      if (!candidates.contains(url)) {
        candidates.add(url);
      }
    }
    return candidates;
  }

  Future<void> _loadSavedUrl() async {
    if (_savedUrlLoaded) return;
    _savedUrlLoaded = true;
    try {
      final saved = await _storage.read(key: AppConfig.savedServerUrlKey);
      if (saved != null && AppConfig.isAllowedServerUrl(saved)) {
        _savedUrl = saved;
        AppConfig.baseUrl.value = saved;
      }
    } catch (_) {
      // Хранилище недоступно — используем список адресов по умолчанию.
    }
  }

  Future<void> _saveUrl(String url) async {
    _savedUrl = url;
    try {
      await _storage.write(
        key: AppConfig.savedServerUrlKey,
        value: url,
      );
    } catch (_) {
      // Ошибка сохранения не должна прерывать прозвон.
    }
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
              receiveTimeout: _timeout,
              sendTimeout: _timeout,
            ),
          )
          .timeout(_timeout);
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
