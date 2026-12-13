import '../../../../core/utils/rol_label.dart';
import '../bloc/auth_state.dart';

/// true si el usuario autenticado es de oficina: todos sus roles son de
/// jefatura/administración y su ficha de personal no es de ambulancia.
///
/// En ese caso el modo "Mi turno" se adapta: sin pestañas de Servicios ni
/// Vehículo y sin accesos rápidos de ambulancia (checklist, caducidades…).
bool esPerfilOficina(AuthState state) {
  if (state is! AuthAuthenticated) {
    return false;
  }
  return rolesSoloOficina(state.user.roles, categoria: state.personal?.categoria);
}
