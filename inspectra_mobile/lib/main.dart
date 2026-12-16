import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/di/app_services.dart';
import 'features/auth/auth_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final services = AppServices.instance;
  final authProvider = AuthProvider(
    services.authRepository,
    syncService: services.syncService,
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

  // Синхронизация выполняется только по явному действию пользователя
  // (кнопки создания/начала/завершения инспекции). Здесь — только повтор
  // отложенного запроса, если связь появилась после его нажатия.
  connectivity.addListener(() {
    if (connectivity.online) {
      services.syncService.onConnectivityRestored();
    }
  });
  connectivity.start();

  // Восстанавливаем сохранённую сессию после старта UI.
  // Параллельно автоопределяем сервер: пробуем адреса из фиксированного списка
  // и выбираем первый живой. Если ни один не отвечает — остаёмся офлайн.
  unawaited(services.serverProbe.probe());
  authProvider.bootstrap().then((_) {
    services.syncService.onConnectivityRestored();
  });
}
