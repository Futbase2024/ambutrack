import 'package:ambutrack_web/core/auth/enums/app_module.dart';
import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/auth/permissions/crud_permissions.dart';
import 'package:ambutrack_web/core/auth/permissions/role_permissions.dart';
import 'package:ambutrack_web/features/auth/domain/entities/user_entity.dart';
import 'package:ambutrack_web/features/auth/domain/repositories/auth_repository.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/personal_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Servicio para gestionar roles y permisos de usuarios
@lazySingleton
class RoleService {
  RoleService(this._authRepository, this._personalRepository);

  final AuthRepository _authRepository;
  final PersonalRepository _personalRepository;

  PersonalEntity? _cachedPersonal;
  DateTime? _cacheTime;
  static const Duration _cacheDuration = Duration(minutes: 5);

  /// Obtiene el Personal del usuario autenticado actual
  Future<PersonalEntity?> getCurrentPersonal() async {
    // Verificar cache
    if (_cachedPersonal != null &&
        _cacheTime != null &&
        DateTime.now().difference(_cacheTime!) < _cacheDuration) {
      return _cachedPersonal;
    }

    try {
      // 1. Obtener UUID del usuario autenticado
      final String? userId = _authRepository.currentUser?.uid;

      if (userId == null) {
        debugPrint('🔐 RoleService: No hay usuario autenticado');
        return null;
      }

      // 2. Buscar PersonalEntity por usuarioId
      final List<PersonalEntity> todosPersonal =
          await _personalRepository.getAll();

      final PersonalEntity? personal = todosPersonal.cast<PersonalEntity?>().firstWhere(
        (PersonalEntity? p) => p?.usuarioId == userId,
        orElse: () => null,
      );

      if (personal == null) {
        debugPrint('🔐 RoleService: No se encontró Personal para usuario $userId');
        return null;
      }

      // Cachear resultado
      _cachedPersonal = personal;
      _cacheTime = DateTime.now();

      debugPrint('🔐 RoleService: Personal encontrado: ${personal.nombreCompleto} (${personal.id})');

      return personal;
    } catch (e) {
      debugPrint('🔐 RoleService: ❌ Error al obtener Personal: $e');
      return null;
    }
  }

  /// Obtiene el rol PRINCIPAL del usuario autenticado (`usuarios.rol`).
  ///
  /// Para permisos usar [getCurrentUserRoles] / [canCreate] / [hasAccessToRoute], que suman todos sus roles.
  Future<UserRole> getCurrentUserRole() async {
    // ✅ CORREGIDO: Obtener rol desde tabla usuarios (AuthService)
    // NO desde tabla personal (que es solo para empleados)
    final String? rolString = _authRepository.currentUser?.rol;

    if (rolString == null || rolString.isEmpty) {
      debugPrint('🔐 RoleService: ⚠️ Usuario sin rol asignado → Rol por defecto: operador');
      return UserRole.operador;
    }

    final UserRole role = UserRole.fromString(rolString);

    debugPrint('🔐 RoleService: Rol del usuario: ${role.label} (${role.value})');

    return role;
  }

  /// Obtiene el rol del usuario actual de forma síncrona
  /// Usa el usuario en cache del AuthRepository
  UserRole getCurrentUserRoleSync() {
    final String? rolString = _authRepository.currentUser?.rol;
    if (rolString == null || rolString.isEmpty) {
      return UserRole.operador;
    }
    return UserRole.fromString(rolString);
  }

  /// Roles efectivos del usuario actual (principal primero + adicionales de `usuario_roles`)
  ///
  /// Los permisos de la interfaz son la UNIÓN de todos ellos.
  List<UserRole> getCurrentUserRolesSync() {
    final UserEntity? user = _authRepository.currentUser;
    final List<String> codigos = <String>[
      if (user?.rol != null && user!.rol!.isNotEmpty) user.rol!,
      ...?user?.roles,
    ];
    if (codigos.isEmpty) {
      return const <UserRole>[UserRole.operador];
    }
    return codigos.map(UserRole.fromString).toSet().toList();
  }

  /// Rol con el que se configura el dashboard: el principal, salvo que sea operativo
  /// (conductor/sanitario, que no usan la web) y tenga algún rol de gestión adicional
  UserRole getRolDashboardSync() {
    final List<UserRole> roles = getCurrentUserRolesSync();
    return roles.firstWhere((UserRole r) => !r.isOperative, orElse: () => roles.first);
  }

  /// Versión asíncrona de [getCurrentUserRolesSync]
  Future<List<UserRole>> getCurrentUserRoles() async => getCurrentUserRolesSync();

  /// true si el usuario actual tiene alguno de [roles]
  bool tieneAlgunRol(Iterable<UserRole> roles) => getCurrentUserRolesSync().any(roles.contains);

  /// Rol con el que se gestionan cuentas de usuario: el de más alcance que tenga
  UserRole getRolGestionUsuariosSync() {
    final List<UserRole> roles = getCurrentUserRolesSync();
    if (roles.contains(UserRole.admin)) {
      return UserRole.admin;
    }
    if (roles.contains(UserRole.jefePersonal)) {
      return UserRole.jefePersonal;
    }
    return roles.first;
  }

  /// Verifica si el usuario actual tiene acceso a un módulo (con cualquiera de sus roles)
  Future<bool> hasAccessToModule(AppModule module) async {
    final List<UserRole> roles = await getCurrentUserRoles();
    final bool hasAccess = roles.any((UserRole r) => RolePermissions.hasAccessToModule(r, module));
    debugPrint('🔐 RoleService: ¿Acceso a ${module.label}? $hasAccess (Roles: ${_labels(roles)})');
    return hasAccess;
  }

  /// Verifica si el usuario actual tiene acceso a una ruta (con cualquiera de sus roles)
  Future<bool> hasAccessToRoute(String route) async {
    final List<UserRole> roles = await getCurrentUserRoles();
    final bool hasAccess = roles.any((UserRole r) => RolePermissions.hasAccessToRoute(r, route));
    debugPrint('🔐 RoleService: ¿Acceso a ruta $route? $hasAccess (Roles: ${_labels(roles)})');
    return hasAccess;
  }

  /// Módulos permitidos para el usuario actual (unión de todos sus roles)
  Future<List<AppModule>> getAllowedModules() async {
    final List<UserRole> roles = await getCurrentUserRoles();
    final List<AppModule> modules = <AppModule>{
      for (final UserRole r in roles) ...RolePermissions.getModulesForRole(r),
    }.toList();
    debugPrint('🔐 RoleService: Módulos permitidos para ${_labels(roles)}: ${modules.length}');
    return modules;
  }

  /// Puede crear en [module] con alguno de sus roles
  Future<bool> canCreate(AppModule module) async => canCreateSync(module);

  /// Puede editar en [module] con alguno de sus roles
  Future<bool> canUpdate(AppModule module) async => canUpdateSync(module);

  /// Puede borrar en [module] con alguno de sus roles
  Future<bool> canDelete(AppModule module) async => canDeleteSync(module);

  /// Versión síncrona de [canCreate]
  bool canCreateSync(AppModule module) =>
      getCurrentUserRolesSync().any((UserRole r) => CrudPermissions.canCreate(r, module));

  /// Versión síncrona de [canUpdate]
  bool canUpdateSync(AppModule module) =>
      getCurrentUserRolesSync().any((UserRole r) => CrudPermissions.canUpdate(r, module));

  /// Versión síncrona de [canDelete]
  bool canDeleteSync(AppModule module) =>
      getCurrentUserRolesSync().any((UserRole r) => CrudPermissions.canDelete(r, module));

  /// true si TODOS los roles del usuario son operativos (conductor/sanitario):
  /// no usan la web, su trabajo está en la app móvil
  bool esSoloOperativoSync() => getCurrentUserRolesSync().every((UserRole r) => r.isOperative);

  /// Verifica si el usuario actual es administrador (por cualquiera de sus roles)
  Future<bool> isAdmin() async => tieneAlgunRol(const <UserRole>[UserRole.admin]);

  /// Versión síncrona de [isAdmin]
  bool isAdminSync() => tieneAlgunRol(const <UserRole>[UserRole.admin]);

  /// Verifica si el usuario actual es gestor (admin o algún jefe)
  Future<bool> isManager() async => (await getCurrentUserRoles()).any((UserRole r) => r.isManager);

  /// Verifica si el usuario actual es operativo (conductor, sanitario)
  Future<bool> isOperative() async => (await getCurrentUserRoles()).any((UserRole r) => r.isOperative);

  static String _labels(List<UserRole> roles) => roles.map((UserRole r) => r.label).join(' + ');

  /// Limpia el cache
  void clearCache() {
    _cachedPersonal = null;
    _cacheTime = null;
    debugPrint('🔐 RoleService: Cache limpiado');
  }

  /// Refresca el cache del usuario actual
  Future<PersonalEntity?> refreshCurrentPersonal() async {
    clearCache();
    return getCurrentPersonal();
  }
}
