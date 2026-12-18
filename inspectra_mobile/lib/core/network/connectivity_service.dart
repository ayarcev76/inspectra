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
  bool _serverReachable = false;

  /// Есть ли сетевой транспорт (Wi-Fi/mobile/ethernet/vpn).
  bool get transportOnline => _transportOnline;

  /// Доступен ли сервер по последнему прозвону/запросу.
  bool get serverReachable => _serverReachable;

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
    _subscription =
        _connectivity.onConnectivityChanged.listen(_apply, onError: (_) {});
  }

  void _apply(List<ConnectivityResult> results) {
    final transport = results.any((r) =>
        r == ConnectivityResult.wifi ||
        r == ConnectivityResult.mobile ||
        r == ConnectivityResult.ethernet ||
        r == ConnectivityResult.vpn);
    _setTransportOnline(transport);
  }

  void _setTransportOnline(bool value) {
    if (value == _transportOnline) return;
    _transportOnline = value;
    if (!value) _serverReachable = false;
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

  /// Изменение транспортного состояния в тестах без platform-плагина.
  @visibleForTesting
  void setTransportOnlineForTests(bool value) => _setTransportOnline(value);

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
