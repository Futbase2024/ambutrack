import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Control de caducidades de farmacia (revisión mensual del almacén sanitario)
abstract class ControlFarmaciaRepository {
  Future<List<RevisionFarmaciaEntity>> getRevisiones();

  Future<List<RevisionFarmaciaLineaEntity>> getLineas(String revisionId);

  Future<List<EstadoControlFarmaciaEntity>> getEstadoActual();

  Future<List<ProductoFarmaciaEntity>> getCatalogo();

  Future<Map<String, int>> getStockActual();

  Future<ProductoFarmaciaEntity> crearProducto({required String nombre, required String categoria});

  Future<LecturaControlFarmaciaEntity> leerDocumento(DocumentoControlFarmacia documento);

  Future<ResultadoRevisionFarmacia> registrarRevision({
    required List<LineaRevisionFarmaciaInput> lineas,
    required OrigenRevisionFarmacia origen,
    String? documentoNombre,
    String? observaciones,
  });
}
