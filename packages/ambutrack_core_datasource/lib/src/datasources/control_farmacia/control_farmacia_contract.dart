import 'entities/control_farmacia_entity.dart';

/// Error de negocio del control de farmacia (mensaje legible)
class ControlFarmaciaException implements Exception {
  const ControlFarmaciaException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Control de caducidades de farmacia: revisión mensual (recuento) del almacén sanitario
abstract class ControlFarmaciaDataSource {
  /// Revisiones grabadas, la más reciente primero
  Future<List<RevisionFarmaciaEntity>> getRevisiones({int limite = 60});

  /// Líneas de una revisión, por sección y orden de la hoja
  Future<List<RevisionFarmaciaLineaEntity>> getLineas(String revisionId);

  /// Productos de la hoja de control con lo que hay ahora en el almacén
  Future<List<EstadoControlFarmaciaEntity>> getEstadoActual();

  /// Catálogo de productos activos (para elegir a mano en la revisión)
  Future<List<ProductoFarmaciaEntity>> getCatalogo();

  /// Unidades en el almacén por producto (todos los productos con stock, estén o no en la hoja)
  Future<Map<String, int>> getStockActual();

  /// Da de alta un producto en el catálogo (con caducidad) y lo devuelve
  Future<ProductoFarmaciaEntity> crearProducto({required String nombre, required String categoria});

  /// Lee la hoja (PDF o foto) con IA (edge function `leer-control-farmacia`)
  Future<LecturaControlFarmaciaEntity> leerDocumento(DocumentoControlFarmacia documento);

  /// Graba la revisión: el stock del almacén queda igual a lo contado (RPC `fn_registrar_revision_farmacia`)
  Future<ResultadoRevisionFarmacia> registrarRevision({
    required List<LineaRevisionFarmaciaInput> lineas,
    required OrigenRevisionFarmacia origen,
    String? documentoNombre,
    String? observaciones,
  });

  /// Quita un producto de la hoja de control (no toca el stock)
  Future<void> quitarDeControl(String productoId);
}
