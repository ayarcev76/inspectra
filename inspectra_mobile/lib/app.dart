import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/di/app_services.dart';
import 'core/network/connectivity_service.dart';
import 'core/notifications/push_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_provider.dart';
import 'features/update/update_dialog.dart';
import 'widgets/server_scan_banner.dart';

/// Корневой виджет приложения.
class InspectraApp extends StatefulWidget {
  const InspectraApp({super.key});

  @override
  State<InspectraApp> createState() => _InspectraAppState();
}

class _InspectraAppState extends State<InspectraApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final _router = buildRouter(
    context.read<AuthProvider>(),
    navigatorKey: _navigatorKey,
  );
  Timer? _startupUpdateTimer;
  ConnectivityService? _connectivity;
  bool _updateCheckStarted = false;
  bool _updatePromptShown = false;

  @override
  void initState() {
    super.initState();
    _connectivity = context.read<ConnectivityService>();
    _connectivity!.addListener(_onConnectivityChanged);
    // Проверяем обновления после завершения стартовой заставки.
    _startupUpdateTimer = Timer(
      const Duration(milliseconds: 4500),
      _checkForUpdates,
    );
  }

  @override
  void dispose() {
    _startupUpdateTimer?.cancel();
    _connectivity?.removeListener(_onConnectivityChanged);
    super.dispose();
  }

  void _onConnectivityChanged() {
    if (_connectivity?.transportOnline == true && !_updatePromptShown) {
      unawaited(_checkForUpdates());
    }
  }

  Future<void> _checkForUpdates() async {
    if (_updateCheckStarted || _updatePromptShown) return;
    _updateCheckStarted = true;
    try {
      final service = AppServices.instance.updateService;
      final info = await service.checkForUpdate();
      if (!mounted || info == null || _updatePromptShown) return;
      final currentVersion = await service.getCurrentVersion();
      if (!mounted) return;
      final ctx = _navigatorKey.currentContext;
      if (ctx == null || !ctx.mounted) {
        _updateCheckStarted = false;
        return;
      }
      _updatePromptShown = true;
      await showUpdateDialog(
        ctx,
        info: info,
        service: service,
        currentVersion: currentVersion,
      );
    } catch (_) {
      // Ошибка сети или GitHub не должна мешать запуску приложения.
      _updateCheckStarted = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Инспектра',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: PushService.messengerKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
      builder: (context, child) => Stack(
        children: [
          ?child,
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ServerScanBanner(),
          ),
        ],
      ),
    );
  }
}
