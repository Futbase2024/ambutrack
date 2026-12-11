import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Solicitudes de reposición de material de los vehículos y lotes del almacén (FEFO)
abstract class ReposicionRepository {
  /// Solicitudes visibles, opcionalmente filtradas por estado
  Future<List<SolicitudReposicionEntity>> getSolicitudes({EstadoSolicitudReposicion? estado, int limite = 200});

  /// Lotes del almacén con unidades para un producto, en orden FEFO
  /// Lotes de una línea de dotación del vehículo (los que antes caducan primero)
  Future<List<LoteVehiculoEntity>> getLotesLinea(String stockVehiculoId);

  Future<List<LoteAlmacenEntity>> getLotesAlmacen(String productoId);

  Future<void> servir({
    required String solicitudId,
    required String stockId,
    required int cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  });

  Future<void> rechazar({required String solicitudId, required String motivo});

  /// Servida sin mover stock del almacén (p. ej. cambio de botella de oxígeno por el proveedor)
  Future<void> atenderSinAlmacen({required String solicitudId, required String nota});
}
