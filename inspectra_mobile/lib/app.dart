import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/notifications/push_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_provider.dart';
import 'widgets/server_scan_banner.dart';

/// Корневой виджет приложения.
class InspectraApp extends StatefulWidget {
  const InspectraApp({super.key});

  @override
  State<InspectraApp> createState() => _InspectraAppState();
}

class _InspectraAppState extends State<InspectraApp> {
  late final _router = buildRouter(context.read<AuthProvider>());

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
