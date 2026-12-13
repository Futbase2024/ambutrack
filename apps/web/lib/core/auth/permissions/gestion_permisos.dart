import 'package:ambutrack_web/core/auth/enums/app_module.dart';
import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:flutter/foundation.dart';

/// Tipo de acción CRUD de una pantalla de gestión
enum GestionCrud { crear, editar, borrar }

/// Permisos CRUD del usuario actual en un módulo (unión de todos sus roles)
///
/// Se calculan con `CrudPermissions` vía [RoleService]. Solo ocultan acciones en la
/// interfaz: la seguridad real está en la RLS / Edge Functions.
@immutable
class GestionPermisos {
  const GestionPermisos({required this.crear, required this.editar, required this.borrar});

  /// Permisos del usuario actual en [modulo]; si es null, [todos]
  factory GestionPermisos.de(AppModule? modulo) {
    if (modulo == null) {
      return todos;
    }
    final RoleService roles = getIt<RoleService>();
    return GestionPermisos(
      crear: roles.canCreateSync(modulo),
      editar: roles.canUpdateSync(modulo),
      borrar: roles.canDeleteSync(modulo),
    );
  }

  /// Sin módulo: todo permitido (comportamiento previo de las pantallas)
  static const GestionPermisos todos = GestionPermisos(crear: true, editar: true, borrar: true);

  final bool crear;
  final bool editar;
  final bool borrar;

  /// ¿Está permitida la acción [crud]? (null = acción no CRUD, siempre permitida)
  bool permite(GestionCrud? crud) {
    switch (crud) {
      case null:
        return true;
      case GestionCrud.crear:
        return crear;
      case GestionCrud.editar:
        return editar;
      case GestionCrud.borrar:
        return borrar;
    }
  }

  /// Devuelve [accion] si [crud] está permitido; si no, null (botón oculto/deshabilitado)
  T? si<T extends Object>(GestionCrud crud, T? accion) => permite(crud) ? accion : null;
}
