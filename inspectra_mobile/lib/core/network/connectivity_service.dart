import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Отслеживает доступность сети и сервера, уведомляет UI об офлайн-статусе.
///
/// Транспортный онлайн (Wi-Fi/mobile/ethernet/vpn) ещё не означает, что
/// сервер приложения доступен. Эффективный [online] требует и наличия
/// транспорта, и подтверждённой доступности сервера.
class ConnectivityService extends ChangeNotifier {
  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool _transportOnline = false;
  bool _canScanSubnet = false;
  bool _serverReachable = false;
  bool _searching = false;
  int _scanChecked = 0;
  int _scanTotal = 0;

  /// Есть ли сетевой транспорт (Wi-Fi/mobile/ethernet/vpn).
  bool get transportOnline => _transportOnline;

  /// Есть ли локальная сеть (Wi-Fi/ethernet/VPN), в которой имеет смысл
  /// сканировать подсеть устройства. В мобильной сети сканирование не нужно.
  bool get canScanSubnet => _transportOnline && _canScanSubnet;

  /// Доступен ли сервер по последнему прозвону/запросу.
  bool get serverReachable => _serverReachable;

  /// Идёт ли сейчас сканирование подсети в поисках сервера.
  bool get searching => _searching;

  /// Сколько адресов уже проверено при сканировании подсети.
  int get scanChecked => _scanChecked;

  /// Сколько адресов проверяется при сканировании подсети.
  int get scanTotal => _scanTotal;

  /// Прогресс сканирования подсети от 0 до 1.
  double get scanProgress =>
      _scanTotal > 0 ? (_scanChecked / _scanTotal).clamp(0.0, 1.0) : 0;

  /// Эффективный онлайн: есть транспорт и сервер доступен.
  bool get online => _transportOnline && _serverReachable;
  bool get offline => !online;

  Future<void> start() async {
    try {
      final result = await _connectivity.checkConnectivity();
      _apply(result);
    } catch (_) {
      _setTransportOnline(false);
    }
    _subscription = _connectivity.onConnectivityChanged.listen(
      _apply,
      onError: (_) {},
    );
  }

  void _apply(List<ConnectivityResult> results) {
    final transport = results.any(
      (r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.ethernet ||
          r == ConnectivityResult.vpn,
    );
    final local = results.any(
      (r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet ||
          r == ConnectivityResult.vpn,
    );
    _setTransportOnline(transport, localNetwork: local);
  }

  void _setTransportOnline(bool value, {bool localNetwork = false}) {
    final nextLocal = value && localNetwork;
    if (value == _transportOnline && nextLocal == _canScanSubnet) return;
    _transportOnline = value;
    _canScanSubnet = nextLocal;
    if (!value) {
      _serverReachable = false;
      _searching = false;
      _scanChecked = 0;
      _scanTotal = 0;
    }
    notifyListeners();
  }

  /// Отметить сервер доступным (после успешного прозвона).
  void markServerReachable() {
    if (_serverReachable) return;
    _serverReachable = true;
    notifyListeners();
  }

  /// Отметить сервер недоступным (ошибка сети/прозвона).
  void markServerUnreachable() {
    if (!_serverReachable) return;
    _serverReachable = false;
    notifyListeners();
  }

  /// Начать сканирование подсети: показывается прогресс «Ищу сервер…».
  void startServerScan(int total) {
    _searching = true;
    _scanChecked = 0;
    _scanTotal = total;
    notifyListeners();
  }

  /// Обновить прогресс сканирования подсети.
  void updateServerScan(int checked, int total) {
    _searching = true;
    _scanChecked = checked;
    _scanTotal = total;
    notifyListeners();
  }

  /// Завершить сканирование подсети (успешно или без результата).
  void finishServerScan() {
    if (!_searching && _scanTotal == 0 && _scanChecked == 0) return;
    _searching = false;
    _scanChecked = 0;
    _scanTotal = 0;
    notifyListeners();
  }

  /// Изменение транспортного состояния в тестах без platform-плагина.
  @visibleForTesting
  void setTransportOnlineForTests(bool value, {bool localNetwork = false}) =>
      _setTransportOnline(value, localNetwork: localNetwork);

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
