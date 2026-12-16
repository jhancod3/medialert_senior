import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/auth/auth_controller.dart';
import '../core/auth/auth_models.dart';
import '../features/appointments/appointments_screen.dart';
import '../features/auth/pin_login_screen.dart';
import '../features/auth/pin_setup_screen.dart';
import '../features/auth/profile_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/history/history_screen.dart';
import '../features/medicines/medicines_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/today/today_screen.dart';
import 'main_shell.dart';

/// Rutas del bloque de acceso. Ninguna es accesible cuando el usuario ya
/// desbloqueó la aplicación, y viceversa.
const _authLocations = <String>{
  '/bienvenida',
  '/registro',
  '/crear-pin',
  '/login',
};

/// Router único de la aplicación. Las pantallas de acceso no se abren a mano:
/// el `redirect` decide según el estado de [authProvider].
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);

  ref.listen<AuthState>(authProvider, (previous, next) {
    if (previous?.stage != next.stage) refresh.value++;
  });

  return GoRouter(
    initialLocation: '/hoy',
    refreshListenable: refresh,
    redirect: (context, state) {
      final stage = ref.read(authProvider).stage;
      final location = state.matchedLocation;
      final inAuth = _authLocations.contains(location);

      return switch (stage) {
        AuthStage.welcome => location == '/bienvenida' ? null : '/bienvenida',
        AuthStage.profile => location == '/registro' ? null : '/registro',
        AuthStage.createPin => location == '/crear-pin' ? null : '/crear-pin',
        AuthStage.locked => location == '/login' ? null : '/login',
        AuthStage.unlocked => inAuth ? '/hoy' : null,
      };
    },
    routes: [
      GoRoute(
        path: '/bienvenida',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/registro',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/crear-pin',
        builder: (context, state) => const PinSetupScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const PinLoginScreen(),
      ),
      GoRoute(
        path: '/historial',
        builder: (context, state) => const HistoryScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/hoy',
                builder: (context, state) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/citas',
                builder: (context, state) => const AppointmentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/medicinas',
                builder: (context, state) => const MedicinesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/ajustes',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
