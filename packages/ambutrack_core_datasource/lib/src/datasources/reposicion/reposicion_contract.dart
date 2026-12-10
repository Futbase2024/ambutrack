import 'entities/lote_vehiculo_entity.dart';
import 'entities/solicitud_reposicion_entity.dart';

/// Error de una operación de reposición.
///
/// [requiereMotivoFefo] es true cuando se eligió un lote que no es el que antes caduca y falta el motivo.
class ReposicionException implements Exception {
  const ReposicionException(this.mensaje, {this.requiereMotivoFefo = false});

  final String mensaje;
  final bool requiereMotivoFefo;

  @override
  String toString() => mensaje;
}

/// Lotes por línea de dotación, FEFO, reponer/devolver y solicitudes de reposición
abstract class ReposicionDataSource {
  // ---------------------------------------------------------------- Lotes
  /// Lotes de una línea de `stock_vehiculo` (los que antes caducan primero)
  Future<List<LoteVehiculoEntity>> getLotesLinea(String stockVehiculoId);

  /// Lotes del almacén con unidades para un producto, en orden FEFO (el primero válido lleva `esFefo`)
  Future<List<LoteAlmacenEntity>> getLotesAlmacen(String productoId);

  /// Almacén → vehículo. Si el lote no es FEFO hace falta [motivoNoFefo]
  Future<void> transferirLote({
    required String stockId,
    required String vehiculoId,
    required int cantidad,
    String? motivo,
    String? motivoNoFefo,
  });

  /// Baja del lote (caducado) + entrada desde el almacén, todo o nada
  Future<void> reponerLote({required String loteId, required String stockId, int? cantidad, String? motivoNoFefo});

  /// Vehículo → almacén (no admite lotes caducados)
  Future<void> devolverAAlmacen({required String loteId, required String almacenId, int? cantidad, String? motivo});

  /// Baja de unidades de un lote (caducado → movimiento `caducidad`)
  Future<void> bajaLote({required String loteId, int? cantidad, String? motivo});

  /// Alta de unidades en el vehículo sin pasar por almacén
  Future<Map<String, dynamic>> registrarLote({
    required String vehiculoId,
    required String productoId,
    required int cantidad,
    String? lote,
    DateTime? fechaCaducidad,
    String? motivo,
  });

  /// Corrige lote, caducidad o cantidad de un lote concreto
  Future<void> editarLote({required String loteId, String? lote, DateTime? fechaCaducidad, required int cantidad});

  // ---------------------------------------------------------- Solicitudes
  /// Crea una solicitud y avisa a los jefes de mantenimiento. Devuelve su id
  Future<String> solicitar({
    required String vehiculoId,
    required String productoId,
    required int cantidad,
    required CausaReposicion causa,
    String? observaciones,
    String? loteVehiculoId,
  });

  /// Solicitudes visibles (las propias o todas si es personal de almacén)
  Future<List<SolicitudReposicionEntity>> getSolicitudes({
    EstadoSolicitudReposicion? estado,
    String? solicitadoPor,
    int limite = 100,
  });

  /// Sirve la solicitud desde un lote del almacén (FEFO; motivo si se elige otro)
  Future<void> servir({
    required String solicitudId,
    required String stockId,
    int? cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  });

  Future<void> rechazar({required String solicitudId, required String motivo});

  Future<void> anular(String solicitudId);
}
