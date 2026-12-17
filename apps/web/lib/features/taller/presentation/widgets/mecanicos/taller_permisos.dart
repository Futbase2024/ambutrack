import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/auth/domain/repositories/auth_repository.dart';

/// Reglas de taller según los roles del usuario actual (multirol = unión).
///
/// La BD es la fuente de verdad (triggers); esto solo evita ofrecer en la
/// interfaz acciones que la BD rechazaría.
class TallerPermisos {
  const TallerPermisos._();

  static RoleService get _roles => getIt<RoleService>();

  /// Admin o jefe de mantenimiento: puede cerrar, anular y reabrir órdenes y confirmar averías
  static bool esJefe() => _roles.tieneAlgunRol(const <UserRole>[UserRole.admin, UserRole.jefeMantenimiento]);

  /// Mecánico sin rol de jefe (ve por defecto solo sus órdenes)
  static bool esSoloMecanico() => !esJefe() && _roles.tieneAlgunRol(const <UserRole>[UserRole.mecanico]);

  /// ID (usuarios.id = auth.uid) del usuario actual
  static String? usuarioId() => getIt<AuthRepository>().currentUser?.uid;
}
