import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import 'routes/routes.dart';

export 'routes/route_transitions.dart' show GoRouterRefreshStream;

/// Memoria de navegación para hot restart
/// Las variables estáticas se preservan durante hot restart
class _RouterMemory {
  static String? _lastLocation;
  static bool _isInitialized = false;

  /// Guardar ubicación actual
  static void save(String location) {
    if (location != '/login') {
      _lastLocation = location;
    }
  }

  /// Obtener ubicación inicial
  /// Primera vez: null (usa default de GoRouter)
  /// Hot restart: ubicación guardada
  static String? get initialLocation {
    if (!_isInitialized) {
      _isInitialized = true;
      return null; // Primera ejecución: no usar memoria
    }
    return _lastLocation; // Hot restart: usar memoria
  }
}

/// Configuración del router de AmbuTrack Mobile
///
/// Define las rutas principales con protección de autenticación:
/// 1. /login - Login (pública)
/// 2. / - Home Android (protegida)
/// 3. /registro-horario - Fichar entrada/salida (protegida)
/// 4. /checklist-ambulancia - Revisión pre-servicio (protegida)
/// 5. /partes-diarios - Parte diario: resumen de la jornada (protegida)
/// 6. /incidencias - Redirige a /vehiculo/reportar-incidencia
/// 7. /servicios - Mis servicios/traslados del día (protegida)
/// 8. /servicios/historico - Histórico de servicios (protegida)
/// 9. /servicios/:id - Detalle de traslado (protegida)
/// 10. /perfil - Mi perfil (protegida)
///
/// Las rutas de cada feature viven en `routes/`.
GoRouter createAppRouter(AuthBloc authBloc) {
  return GoRouter(
    initialLocation: _RouterMemory.initialLocation,
    // El orden se mantiene idéntico al original
    routes: <RouteBase>[
      loginRoute(),
      homeRoute(),
      registroHorarioRoute(),
      checklistAmbulanciaRoute(),
      partesDiariosRoute(),
      incidenciasRedirectRoute(),
      perfilRoute(),
      notificacionesRoute(),
      serviciosRoute(),
      tramitesRoute(),
      vehiculoRoute(),
      vestuarioRoute(),
    ],

    // Protección de rutas basada en AuthBloc
    redirect: (BuildContext context, GoRouterState state) => _authRedirect(authBloc, state),

    // Escuchar cambios del AuthBloc para refrescar rutas
    refreshListenable: GoRouterRefreshStream(authBloc.stream),

    errorBuilder: (BuildContext context, GoRouterState state) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: SafeArea(
          child: Center(
            child: Text('Error: ${state.error?.toString()}'),
          ),
        ),
      );
    },
  );
}

/// Guard de autenticación global
String? _authRedirect(AuthBloc authBloc, GoRouterState state) {
  final authState = authBloc.state;
  final isAuthenticated = authState is AuthAuthenticated;
  final isLoginRoute = state.matchedLocation == '/login';

  // Guardar ubicación para hot restart
  _RouterMemory.save(state.matchedLocation);

  // Si no está autenticado y no está en login, redirigir a login
  if (!isAuthenticated && !isLoginRoute) {
    debugPrint('🔒 [Router] Ruta protegida, redirigiendo a /login');
    return '/login';
  }

  // Si está autenticado y está en login, ir al home (solo primera vez)
  if (isAuthenticated && isLoginRoute) {
    debugPrint('✅ [Router] Ya autenticado, redirigiendo a /');
    return '/';
  }

  // No redirigir en ningún otro caso
  return null;
}
