import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/di/app_services.dart';
import 'features/auth/auth_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final services = AppServices.instance;
  final authProvider = AuthProvider(services.authRepository);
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

  // При появлении сети запускаем отложенную синхронизацию.
  connectivity.addListener(() {
    if (connectivity.online) {
      services.syncService.runOnce();
    }
  });
  connectivity.start();

  // Периодическая отправка накопленных офлайн-данных на бэкенд.
  Timer.periodic(AppConfig.syncInterval, (_) {
    if (connectivity.online) {
      services.syncService.runOnce();
    }
  });

  // Восстанавливаем сохранённую сессию после старта UI.
  authProvider.bootstrap();
}
