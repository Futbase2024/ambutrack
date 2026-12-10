/// Contrato de datos auxiliares del perfil del trabajador
abstract class PerfilRepository {
  /// Nombre comercial de la empresa del trabajador (null si no se encuentra)
  Future<String?> obtenerNombreEmpresa(String empresaId);
}
