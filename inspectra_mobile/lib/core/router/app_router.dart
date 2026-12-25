import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/auth/bootstrap_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/checklists/checklist_filler_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/inspections/inspection_create_screen.dart';
import '../../features/inspections/inspection_detail_screen.dart';
import '../../features/inspections/inspections_list_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/splash/splash_screen.dart';
import 'route_observer.dart';

const String kHomePath = '/home';
const String kInspectionsPath = '/inspections';
const String kNotificationsPath = '/notifications';

/// Минимальное время показа анимированной заставки (полный проигрыш).
const Duration _minSplashDuration = kSplashAnimationDuration;

/// Верхний предел показа заставки — застраховка от зависания, если
/// восстановление сессии затянулось (например, долгий прозвон сервера).
const Duration _maxSplashDuration = Duration(milliseconds: 7000);

/// Построить конфигурацию маршрутов с защитой по состоянию аутентификации.
GoRouter buildRouter(
  AuthProvider auth, {
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  final splashUntil = DateTime.now().add(_minSplashDuration);
  final splashForceUntil = DateTime.now().add(_maxSplashDuration);

  GoRouter? router;
  router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: kHomePath,
    observers: [appRouteObserver],
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final now = DateTime.now();
      // Заставка держится, пока не завершилось восстановление сессии
      // и не минул хотя бы один полный проигрыш анимации. Жёсткий предел
      // `splashForceUntil` защищает от бесконечного ожидания сети.
      final holdSplash = (auth.initializing &&
              now.isBefore(splashForceUntil)) ||
          now.isBefore(splashUntil);
      if (holdSplash) {
        return location == '/splash' ? null : '/splash';
      }
      final isLogin = location == '/login';
      if (!auth.isAuthenticated) {
        return isLogin ? null : '/login';
      }
      if (auth.needsBootstrap) {
        return location == '/bootstrap' ? null : '/bootstrap';
      }
      if (isLogin || location == '/splash' || location == '/bootstrap') {
        return kHomePath;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/bootstrap',
        builder: (context, state) => const BootstrapScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      // Домашняя страница (дашборд) — точка входа после авторизации.
      GoRoute(
        path: kHomePath,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: kInspectionsPath,
        builder: (context, state) => const InspectionsListScreen(),
      ),
      GoRoute(
        path: '/inspections/new',
        builder: (context, state) => const InspectionCreateScreen(),
      ),
      GoRoute(
        path: '/inspections/:id',
        builder: (context, state) => InspectionDetailScreen(
          inspectionId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/checklists/:inspectionId/:checklistId',
        builder: (context, state) => ChecklistFillerScreen(
          inspectionId: state.pathParameters['inspectionId']!,
          checklistId: state.pathParameters['checklistId']!,
        ),
      ),
      GoRoute(
        path: kNotificationsPath,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
  // Принудительно пересчитываем редиректы в момент окончания анимации
  // сплэша и при наступлении жёсткого лимита: GoRouter перерисовывает
  // маршруты только по refreshListenable или навигации, а таймер здесь —
  // единственный триггер, гарантирующий уход со сплэша.
  Timer(_minSplashDuration, () => router?.refresh());
  Timer(_maxSplashDuration, () => router?.refresh());
  return router;
}