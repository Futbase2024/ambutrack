import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Consulta de medicamentos en CIMA (AEMPS) para el catálogo de productos
abstract class CimaRepository {
  /// Presentaciones con ese Código Nacional
  Future<List<PresentacionCimaEntity>> buscarPorCn(String codigoNacional);

  /// Presentaciones comercializadas cuyo nombre contiene [nombre]
  Future<List<PresentacionCimaEntity>> buscarPorNombre(String nombre);
}
