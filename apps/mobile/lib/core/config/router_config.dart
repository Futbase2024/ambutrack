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

/// Navegador raíz: pantallas a pantalla completa (sin barra inferior)
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Configuración del router de AmbuTrack Mobile
///
/// Define las rutas principales con protección de autenticación:
/// 1. /login - Login (pública)
/// 2. Shell con barra inferior: / (Inicio), /servicios, /vehiculo, /tramites, /perfil
///    (sus subrutas — detalle de traslado, caducidades… — se abren a pantalla completa)
/// 3. /registro-horario - Fichar entrada/salida (protegida)
/// 4. /checklist-ambulancia - Revisión pre-servicio (protegida)
/// 5. /partes-diarios - Parte diario: resumen de la jornada (protegida)
/// 6. /incidencias - Redirige a /vehiculo/reportar-incidencia
/// 7. /notificaciones, /vestuario, /mi-cuadrante y /taller/ordenes (protegidas)
/// 8. Modos de jefatura (multirol), cada uno con su barra inferior:
///    /jefe-personal/..., /jefe-mantenimiento/..., /mecanico/..., /farmacia/... y /trafico/... (solo con el rol)
///
/// Las rutas de cada feature viven en `routes/`.
GoRouter createAppRouter(AuthBloc authBloc) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: _RouterMemory.initialLocation,
    routes: <RouteBase>[
      loginRoute(),
      appShellRoute(_rootNavigatorKey),
      jefePersonalShellRoute(_rootNavigatorKey),
      jefeMantenimientoShellRoute(_rootNavigatorKey),
      mecanicoShellRoute(_rootNavigatorKey),
      responsableFarmaciaShellRoute(_rootNavigatorKey),
      jefeTraficoShellRoute(_rootNavigatorKey),
      registroHorarioRoute(),
      checklistAmbulanciaRoute(),
      partesDiariosRoute(),
      incidenciasRedirectRoute(),
      notificacionesRoute(),
      vestuarioRoute(),
      miCuadranteRoute(),
      tallerOrdenesRoute(),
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

  // Modos de jefatura: solo con el rol correspondiente (multirol)
  if (authState is AuthAuthenticated) {
    final String? sinRol = redireccionModo(state.matchedLocation, authState.user.roles);
    if (sinRol != null) {
      return sinRol;
    }
  }

  // Si está autenticado y está en login, entrar en el último modo usado (o "Mi turno")
  if (authState is AuthAuthenticated && isLoginRoute) {
    final String destino = rutaInicialDeUsuario(authState.user.id, authState.user.roles);
    debugPrint('✅ [Router] Ya autenticado, redirigiendo a $destino');
    return destino;
  }

  // No redirigir en ningún otro caso
  return null;
}
