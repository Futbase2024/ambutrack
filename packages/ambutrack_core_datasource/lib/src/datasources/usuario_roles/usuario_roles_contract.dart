/// Roles adicionales de los usuarios (multirol).
///
/// El rol principal sigue en `usuarios.rol`; aquí solo se gestionan los roles
/// extra de `usuario_roles`. Los permisos efectivos son la unión de ambos.
abstract class UsuarioRolesDataSource {
  /// Roles adicionales de cada usuario de la empresa: `{usuarioId: [rol, ...]}`
  Future<Map<String, List<String>>> getAdicionalesPorUsuario();

  /// Roles adicionales de un usuario
  Future<List<String>> getAdicionales(String usuarioId);

  /// Sustituye los roles adicionales de un usuario (solo admin).
  ///
  /// Devuelve los roles efectivos resultantes (principal + adicionales).
  Future<List<String>> guardarAdicionales(String usuarioId, List<String> roles);
}
