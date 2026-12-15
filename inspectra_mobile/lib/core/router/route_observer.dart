import 'package:flutter/widgets.dart';

/// Глобальный наблюдатель маршрутов для обновления экранов при возврате.
final RouteObserver<ModalRoute<dynamic>> appRouteObserver =
    RouteObserver<ModalRoute<dynamic>>();

class _ResumeObserver with WidgetsBindingObserver {
  _ResumeObserver(this.onResume);

  final VoidCallback onResume;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      onResume();
    }
  }
}

/// Миксин для экранов, которые должны перечитывать данные каждый раз,
/// когда становятся видимыми (возврат назад, возврат приложения из фона).
mixin RefreshOnShowMixin<T extends StatefulWidget> on State<T>
    implements RouteAware {
  ModalRoute<dynamic>? _observedRoute;
  late final _ResumeObserver _resumeObserver = _ResumeObserver(onScreenShown);

  /// Обновить данные экрана (реализуется в State).
  void onScreenShown();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_resumeObserver);
    // Экран должен обновиться и при первом показе (включая синхронизацию
    // на старте приложения), а не только при возврате назад.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) onScreenShown();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _observedRoute) {
      if (_observedRoute != null) {
        appRouteObserver.unsubscribe(this);
      }
      _observedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(_resumeObserver);
    super.dispose();
  }

  @override
  void didPopNext() {
    onScreenShown();
  }

  @override
  void didPush() {}

  @override
  void didPop() {}

  @override
  void didPushNext() {}
}
