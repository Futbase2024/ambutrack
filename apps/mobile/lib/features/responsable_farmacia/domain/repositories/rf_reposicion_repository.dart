import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Reposición de material para el responsable de farmacia y material: solicitudes, FEFO, reponer y devolver
abstract class RfReposicionRepository {
  /// Solicitudes de la empresa (pendientes y recientes)
  Future<List<SolicitudReposicionEntity>> getSolicitudes({EstadoSolicitudReposicion? estado});

  /// Lotes del almacén con unidades para un producto, en orden FEFO
  Future<List<LoteAlmacenEntity>> getLotesAlmacen(String productoId);

  Future<void> servir({
    required String solicitudId,
    required String stockId,
    required int cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  });

  /// Reserva el lote y las unidades (la solicitud pasa a `preparada`)
  Future<void> preparar({
    required String solicitudId,
    required String stockId,
    required int cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  });

  /// Entrega lo preparado: el stock reservado pasa al vehículo
  Future<void> entregar(String solicitudId);

  /// Vacía a recarga + llena del almacén + nivel al 100 %
  Future<void> cambiarBotella({
    required String stockVehiculoId,
    required int posicion,
    required String stockId,
    String? motivoNoFefo,
  });

  Future<void> rechazar({required String solicitudId, required String motivo});

  /// Marca la solicitud como servida sin mover stock del almacén (p. ej. cambio de botella por el proveedor)
  Future<void> atenderSinAlmacen({required String solicitudId, required String nota});

  /// Almacén → vehículo (FEFO: motivo si el lote no es el que antes caduca)
  Future<void> transferir({
    required String stockId,
    required String vehiculoId,
    required int cantidad,
    String? motivoNoFefo,
  });

  /// Lotes de una línea de dotación del vehículo
  Future<List<LoteVehiculoEntity>> getLotesLinea(String stockVehiculoId);

  /// Baja del lote (caducado) + entrada desde el almacén
  Future<void> reponer({required String loteId, required String stockId, int? cantidad, String? motivoNoFefo});

  /// Devuelve unidades vigentes al almacén central
  Future<void> devolver({required String loteId, required int cantidad, String? motivo});

  /// Pasa unidades vigentes de un lote a otro vehículo (mismo lote y caducidad)
  Future<void> traspasar({
    required String loteId,
    required String vehiculoDestinoId,
    required int cantidad,
    String? motivo,
  });

  /// Baja de unidades de un lote (caducado o roto)
  Future<void> baja({required String loteId, int? cantidad, String? motivo});
}
