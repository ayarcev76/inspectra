import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/di/app_services.dart';
import 'features/auth/auth_provider.dart';

const Duration _serverProbeRetryInterval = Duration(seconds: 30);

Future<void> _probeAndSync(
  AppServices services, {
  required bool forceFullScan,
}) async {
  final url = await services.serverProbe.probe(forceFullScan: forceFullScan);
  if (url != null) {
    await services.syncService.onConnectivityRestored();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final services = AppServices.instance;
  await services.pushService.initialize();
  final authProvider = AuthProvider(
    services.authRepository,
    syncService: services.syncService,
    pushService: services.pushService,
  );
  final connectivity = services.connectivity;

  runApp(
    MultiProvider(
      providers: [
        Provider<AppServices>.value(value: services),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider.value(value: connectivity),
      ],
      child: const InspectraApp(),
    ),
  );

  // При изменении транспортной сети заново определяем живой сервер и только
  // затем запускаем отложенную синхронизацию. Изменения доступности сервера
  // (serverReachable) здесь игнорируются, чтобы не зациклить прозвон.
  var lastTransportOnline = connectivity.transportOnline;
  connectivity.addListener(() {
    final transportOnline = connectivity.transportOnline;
    if (transportOnline == lastTransportOnline) return;
    lastTransportOnline = transportOnline;
    if (transportOnline) {
      unawaited(_probeAndSync(services, forceFullScan: true));
    } else {
      services.serverProbe.markUnreachable();
    }
  });
  connectivity.start();

  // Восстанавливаем сохранённую сессию после старта UI.
  // Параллельно автоопределяем сервер: сначала проверяем сохранённый рабочий
  // адрес, затем адреса из фиксированного списка. Если ни один не отвечает —
  // остаёмся офлайн с локальными данными.
  unawaited(services.serverProbe.probe());
  unawaited(
    authProvider.bootstrap().then((_) async {
      if (!connectivity.transportOnline) return;
      await _probeAndSync(services, forceFullScan: false);
    }),
  );

  // Периодически проверяем доступность сервера (индикатор-лампочка) и, если
  // сервер недоступен, ищем его заново. Если сервер доступен, но остались
  // несинхронизированные данные — запускаем автоматическую синхронизацию.
  Timer.periodic(_serverProbeRetryInterval, (_) {
    if (!connectivity.transportOnline) return;
    unawaited(_periodicServerCheck(services));
  });
}

Future<void> _periodicServerCheck(AppServices services) async {
  final connectivity = services.connectivity;
  if (!connectivity.serverReachable) {
    await _probeAndSync(services, forceFullScan: true);
    return;
  }
  final url = await services.serverProbe.probe(forceFullScan: true);
  if (url == null) return;
  await services.syncService.autoSyncIfPending();
}
