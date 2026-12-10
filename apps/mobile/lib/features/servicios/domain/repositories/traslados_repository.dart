import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Contrato del repositorio de traslados
/// Siguiendo el patrón pass-through, este repositorio simplemente delega al datasource
abstract class TrasladosRepository {
  /// Obtiene todos los traslados asignados al conductor actual
  Future<List<TrasladoEntity>> getByIdConductor(String idConductor);

  /// Obtiene los traslados activos del conductor (no finalizados/cancelados)
  Future<List<TrasladoEntity>> getActivosByIdConductor(String idConductor);

  /// Obtiene un traslado por ID
  Future<TrasladoEntity> getById(String id);

  /// Obtiene traslados por rango de fechas
  Future<List<TrasladoEntity>> getByRangoFechas({
    required DateTime fechaInicio,
    required DateTime fechaFin,
    String? idConductor,
  });

  /// Obtiene traslados por estado
  Future<List<TrasladoEntity>> getByEstado({
    required EstadoTraslado estado,
    String? idConductor,
  });

  /// Cambia el estado de un traslado
  Future<TrasladoEntity> cambiarEstado({
    required String idTraslado,
    required EstadoTraslado nuevoEstado,
    required String idUsuario,
    UbicacionEntity? ubicacion,
    String? observaciones,
  });

  /// Cambia el estado y, si no hay conexión, lo guarda en la cola offline
  ///
  /// Devuelve el traslado actualizado (del servidor, o aplicado en local si
  /// quedó pendiente). Respeta el orden: si ya hay cambios en cola para ese
  /// traslado, el nuevo también se encola.
  Future<CambioEstadoResultado> cambiarEstadoConCola({
    required TrasladoEntity traslado,
    required EstadoTraslado nuevoEstado,
    required String idUsuario,
    UbicacionEntity? ubicacion,
    String? observaciones,
  });

  /// Envía los cambios de estado pendientes. Devuelve cuántos se enviaron.
  Future<int> sincronizarPendientes();

  /// Número de cambios de estado pendientes de enviar
  int get cambiosPendientes;

  /// Obtiene el historial de estados de un traslado
  Future<List<HistorialEstadoEntity>> getHistorialEstados(String idTraslado);

  /// Actualiza campos específicos de un traslado
  Future<TrasladoEntity> update({
    required String id,
    required Map<String, dynamic> updates,
  });

  /// Stream de traslados activos del conductor
  Stream<List<TrasladoEntity>> watchActivosByIdConductor(String idConductor);

  /// Stream de un traslado específico
  Stream<TrasladoEntity> watchById(String id);

  /// Stream de eventos de traslados para el conductor especificado
  /// Emite eventos cuando:
  /// - Me asignan un traslado (assigned/reassigned)
  /// - Me quitan un traslado (unassigned/reassigned a otro)
  /// - Cambia el estado de un traslado mío (status_changed)
  ///
  /// [idConductor] ID del conductor a escuchar. Si es null, usa el usuario autenticado.
  /// [onEstadoCanal] estado real del canal Realtime (para el aviso "Sin conexión").
  Stream<TrasladoEventoEntity> streamEventosConductor(
    String? idConductor, {
    void Function(bool conectado, Object? error)? onEstadoCanal,
  });

  /// Cierra todos los canales Realtime activos
  Future<void> disposeRealtimeChannels();
}

/// Resultado de un cambio de estado con soporte offline
class CambioEstadoResultado {
  const CambioEstadoResultado({
    required this.traslado,
    required this.pendienteSincronizar,
  });

  /// Traslado actualizado (del servidor o aplicado en local)
  final TrasladoEntity traslado;

  /// `true` si se guardó en el dispositivo y se enviará al recuperar la conexión
  final bool pendienteSincronizar;
}
