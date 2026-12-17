import 'entities/presentacion_cima_entity.dart';

/// Error al consultar CIMA (mensaje listo para mostrar)
class CimaException implements Exception {
  const CimaException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Consulta del nomenclátor público de medicamentos de la AEMPS (CIMA), solo lectura
abstract class CimaDataSource {
  /// Presentaciones con ese Código Nacional (con o sin punto; vacía si no existe)
  Future<List<PresentacionCimaEntity>> buscarPorCn(String codigoNacional);

  /// Presentaciones comercializadas cuyo nombre contiene [nombre] (mínimo 3 letras, máx. 50 resultados)
  Future<List<PresentacionCimaEntity>> buscarPorNombre(String nombre);
}
