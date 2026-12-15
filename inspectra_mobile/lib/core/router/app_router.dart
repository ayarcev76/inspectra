import 'package:go_router/go_router.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/auth/bootstrap_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/checklists/checklist_filler_screen.dart';
import '../../features/inspections/inspection_create_screen.dart';
import '../../features/inspections/inspection_detail_screen.dart';
import '../../features/inspections/inspections_list_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/splash/splash_screen.dart';
import 'route_observer.dart';

/// Построить конфигурацию маршрутов с защитой по состоянию аутентификации.
GoRouter buildRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/',
    observers: [appRouteObserver],
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (auth.initializing) {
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
        return '/';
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
      GoRoute(
        path: '/',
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
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
}
