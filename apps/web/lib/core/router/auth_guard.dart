import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/auth/domain/repositories/auth_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Guard para proteger rutas que requieren autenticación y autorización
class AuthGuard {
  static final AuthRepository _authRepository = getIt<AuthRepository>();
  static final RoleService _roleService = getIt<RoleService>();

  /// Rutas que no requieren validación de permisos (accesibles por todos los usuarios autenticados)
  static const List<String> _publicAuthenticatedRoutes = <String>[
    '/',
    '/dashboard',
    '/perfil',
    '/403',
    '/logout',
  ];

  /// Pantalla única de los usuarios con solo roles operativos (conductor/sanitario)
  static const String rutaUsaAppMovil = '/usa-app-movil';

  /// Rutas permitidas a los usuarios con solo roles operativos
  static const List<String> _rutasSoloOperativo = <String>[rutaUsaAppMovil, '/logout'];

  /// Verifica si el usuario está autenticado y tiene permisos antes de navegar
  static Future<String?> redirect(BuildContext context, GoRouterState state) async {
    final bool isAuthenticated = _authRepository.isAuthenticated;
    final String currentRoute = state.matchedLocation;
    final bool isLoginRoute = currentRoute == '/login';

    debugPrint('🔐 AuthGuard - Verificando ruta: $currentRoute');
    debugPrint('🔐 AuthGuard - Autenticado: $isAuthenticated');

    // 1. Verificar autenticación básica
    if (!isAuthenticated && !isLoginRoute) {
      debugPrint('❌ AuthGuard - No autenticado, redirigiendo a /login');
      return '/login';
    }

    if (isAuthenticated && isLoginRoute) {
      debugPrint('✅ AuthGuard - Ya autenticado, redirigiendo a /');
      return _roleService.esSoloOperativoSync() ? rutaUsaAppMovil : '/';
    }

    // Conductor / sanitario (sin ningún rol de gestión): no usan la web
    if (isAuthenticated) {
      final String? destino = _redirectSoloOperativo(currentRoute);
      if (destino != null || _rutasSoloOperativo.contains(currentRoute)) {
        return destino;
      }
    }

    // 2. Verificar permisos por rol (solo rutas no públicas)
    if (isAuthenticated && !_isPublicRoute(currentRoute)) {
      return _comprobarPermisos(currentRoute);
    }

    // 3. Permitir navegación
    return null;
  }

  /// '/403' si ninguno de los roles del usuario da acceso a [route]; null si puede entrar
  static Future<String?> _comprobarPermisos(String route) async {
    try {
      debugPrint('🔍 AuthGuard - Validando permisos para: $route');
      if (!await _roleService.hasAccessToRoute(route)) {
        debugPrint('🚫 AuthGuard - Usuario sin permisos para: $route');
        return '/403';
      }
      debugPrint('✅ AuthGuard - Usuario tiene acceso a: $route');
      return null;
    } catch (e) {
      debugPrint('❌ AuthGuard - Error al verificar permisos: $e');
      // En caso de error, redirigir a 403 por seguridad
      return '/403';
    }
  }

  /// Solo roles operativos → únicamente /usa-app-movil (y /logout).
  /// Resto de usuarios → fuera de /usa-app-movil. Devuelve null si no hay que redirigir.
  static String? _redirectSoloOperativo(String route) {
    final bool soloOperativo = _roleService.esSoloOperativoSync();
    if (soloOperativo && !_rutasSoloOperativo.contains(route)) {
      debugPrint('📱 AuthGuard - Usuario solo operativo, redirigiendo a $rutaUsaAppMovil');
      return rutaUsaAppMovil;
    }
    if (!soloOperativo && route == rutaUsaAppMovil) {
      return '/';
    }
    return null;
  }

  /// Verifica si la ruta es pública (no requiere validación de permisos)
  static bool _isPublicRoute(String route) {
    return _publicAuthenticatedRoutes.any((String publicRoute) => route == publicRoute);
  }
}