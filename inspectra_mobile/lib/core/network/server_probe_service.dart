import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';
import 'connectivity_service.dart';

/// Автоопределение доступного сервера.
///
/// Сначала проверяются сохранённый рабочий адрес и адреса из фиксированного
/// списка [AppConfig.allowedServerUrls]. Если ни один не отвечает, а устройство
/// имеет локальный приватный IPv4-интерфейс (Wi‑Fi, ethernet, VPN или точка
/// доступа/тетеринг), сканируется подсеть `/24` по шаблону
/// `http://<ip>:8000/health`. Найденный рабочий адрес сохраняется в защищённом
/// хранилище и проверяется первым при следующем запуске. Если сервер не найден
/// ни одним способом — приложение работает офлайн.
class ServerProbeService {
  ServerProbeService({
    Dio? dio,
    FlutterSecureStorage? storage,
    Duration? timeout,
    ConnectivityService? connectivity,
    List<String>? knownUrls,
    Duration? scanTimeout,
    int scanConcurrency = AppConfig.scanConcurrency,
    Future<List<String>> Function()? subnetHostsProvider,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _timeout = timeout ?? AppConfig.probeTimeout,
       _connectivity = connectivity,
       _knownUrls = knownUrls ?? AppConfig.allowedServerUrls,
       _scanTimeout = scanTimeout ?? AppConfig.scanTimeout,
       _scanConcurrency = scanConcurrency < 1 ? 1 : scanConcurrency,
       _subnetHostsProvider = subnetHostsProvider ?? _defaultSubnetHosts,
       _dio =
           dio ??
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
  final List<String> _knownUrls;
  final Duration _scanTimeout;
  final int _scanConcurrency;
  final Future<List<String>> Function() _subnetHostsProvider;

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
  /// подтверждён (используется при восстановлении связи и периодической
  /// проверке доступности).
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

    Future<String?> accept(String url) async {
      _reachableUrl = url;
      AppConfig.baseUrl.value = url;
      connectivity?.markServerReachable();
      await _saveUrl(url);
      return url;
    }

    for (final url in _candidateUrls()) {
      if (await _isReachable(url)) {
        return accept(url);
      }
    }

    final scanned = await _scanSubnet();
    if (scanned != null) {
      return accept(scanned);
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
    for (final url in _knownUrls) {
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
      await _storage.write(key: AppConfig.savedServerUrlKey, value: url);
    } catch (_) {
      // Ошибка сохранения не должна прерывать прозвон.
    }
  }

  /// Пингует health-эндпоинт сервера по переданному base URL.
  Future<bool> _isReachable(String baseUrl) async {
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || uri.host.isEmpty) return false;
    return _isHealthyHost(
      uri.host,
      scheme: uri.scheme,
      port: uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80),
      timeout: _timeout,
    );
  }

  /// Проверяет health-эндпоинт конкретного хоста и убеждается, что ответ
  /// принадлежит серверу Inspectra (`status == ok`).
  Future<bool> _isHealthyHost(
    String host, {
    String scheme = 'http',
    required int port,
    required Duration timeout,
  }) async {
    try {
      final response = await _dio
          .getUri(
            Uri(
              scheme: scheme,
              host: host,
              port: port,
              path: AppConfig.healthPath,
            ),
            options: Options(
              validateStatus: (s) => s == 200,
              connectTimeout: timeout,
              receiveTimeout: timeout,
              sendTimeout: timeout,
            ),
          )
          .timeout(timeout);
      return _isInspectraHealth(response.data);
    } catch (_) {
      return false;
    }
  }

  bool _isInspectraHealth(dynamic data) {
    dynamic payload = data;
    if (payload is String) {
      try {
        payload = jsonDecode(payload);
      } catch (_) {
        return false;
      }
    }
    return payload is Map && payload['status'] == 'ok';
  }

  /// Сканирует подсеть устройства `/24` в поисках готового сервера.
  ///
  /// Возвращает найденный base URL или null. Прогресс транслируется в
  /// [ConnectivityService] для отображения «Ищу сервер…».
  Future<String?> _scanSubnet() async {
    final connectivity = _connectivity;
    // В режиме точки доступа активным транспортом Android может считать
    // мобильный интернет (Wi-Fi клиент при этом не активен), поэтому
    // достаточно наличия транспорта. Локальные интерфейсы отбирает
    // _defaultSubnetHosts().
    if (connectivity == null || !connectivity.transportOnline) return null;

    List<String> hosts;
    try {
      hosts = await _subnetHostsProvider();
    } catch (_) {
      return null;
    }
    if (hosts.isEmpty) return null;

    connectivity.startServerScan(hosts.length);
    var cancelled = false;
    String? found;
    var checked = 0;
    var next = 0;

    Future<void> worker() async {
      while (!cancelled) {
        final index = next;
        if (index >= hosts.length) return;
        next++;
        final host = hosts[index];
        final ok = await _isHealthyHost(
          host,
          scheme: 'http',
          port: AppConfig.serverPort,
          timeout: _scanTimeout,
        );
        checked++;
        connectivity.updateServerScan(checked, hosts.length);
        if (ok && !cancelled) {
          cancelled = true;
          found = 'http://$host:${AppConfig.serverPort}${AppConfig.apiPrefix}';
        }
      }
    }

    try {
      final workers = hosts.length < _scanConcurrency
          ? hosts.length
          : _scanConcurrency;
      await Future.wait(List.generate(workers, (_) => worker()));
    } finally {
      connectivity.finishServerScan();
    }
    return found;
  }

  /// Определяет адреса для сканирования в подсетях `/24` текущего устройства.
  ///
  /// Учитываются приватные IPv4-интерфейсы Wi‑Fi/Ethernet/VPN и интерфейсы
  /// точки доступа (на Android они могут называться `swlan0`, `softap0`,
  /// `ap0`, `wlan1`, `rndis0` и т.п.). Мобильные интерфейсы (`rmnet*`,
  /// `ccmni*`, `wwan*`) исключаются, чтобы не сканировать сеть оператора.
  static Future<List<String>> _defaultSubnetHosts() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    if (interfaces.isEmpty) return const [];

    bool isCellular(String name) {
      return name.contains('rmnet') ||
          name.contains('ccmni') ||
          name.contains('wwan') ||
          name.contains('pdp') ||
          name.startsWith('clat') ||
          name.startsWith('dummy');
    }

    int priority(NetworkInterface iface) {
      final name = iface.name.toLowerCase();
      if (isCellular(name)) return -1;
      if (name.startsWith('swlan') ||
          name.contains('softap') ||
          name.startsWith('ap') ||
          name.contains('wlan') ||
          name.contains('wifi') ||
          name.contains('rndis') ||
          name.contains('tether') ||
          name.contains('eth') ||
          name.startsWith('en')) {
        return 2;
      }
      return 1;
    }

    final sorted = interfaces.toList()
      ..sort((a, b) => priority(b).compareTo(priority(a)));

    final prefixes = <String>[];
    final ownIps = <String>{};
    for (final iface in sorted) {
      if (priority(iface) < 0) continue;
      for (final address in iface.addresses) {
        if (!_isPrivateIpv4(address.address)) continue;
        ownIps.add(address.address);
        final parts = address.address.split('.');
        if (parts.length != 4) continue;
        final prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
        if (!prefixes.contains(prefix)) prefixes.add(prefix);
      }
    }
    if (prefixes.isEmpty) return const [];

    final hosts = <String>[];
    final seen = <String>{};
    for (final prefix in prefixes) {
      for (var i = 1; i <= 254; i++) {
        final host = '$prefix.$i';
        if (ownIps.contains(host) || !seen.add(host)) continue;
        hosts.add(host);
      }
    }
    return hosts;
  }

  static bool _isPrivateIpv4(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) return false;
    final a = int.tryParse(parts[0]);
    final b = int.tryParse(parts[1]);
    if (a == null || b == null) return false;
    if (a == 10) return true;
    if (a == 192 && b == 168) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
    return false;
  }
}
