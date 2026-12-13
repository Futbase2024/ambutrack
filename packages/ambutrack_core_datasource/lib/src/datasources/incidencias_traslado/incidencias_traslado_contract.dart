import '../traslados/entities/ubicacion_entity.dart';
import 'entities/incidencia_traslado_entity.dart';
import 'entities/incidencia_traslado_enums.dart';
import 'entities/motivo_incidencia_traslado_entity.dart';

/// Contrato del datasource de incidencias de servicio (conductor ↔ coordinación)
abstract class IncidenciasTrasladoDataSource {
  // ───────────── Catálogo de mensajes predefinidos ─────────────

  /// Mensajes predefinidos ordenados por `orden`
  Future<List<MotivoIncidenciaTrasladoEntity>> getMotivos({bool soloActivos = true});

  Future<MotivoIncidenciaTrasladoEntity> createMotivo(MotivoIncidenciaTrasladoEntity motivo);

  Future<MotivoIncidenciaTrasladoEntity> updateMotivo(MotivoIncidenciaTrasladoEntity motivo);

  Future<void> deleteMotivo(String id);

  // ───────────── Conductor ─────────────

  /// Reporta una incidencia. [id] lo genera el cliente (idempotente: un
  /// reintento con el mismo id no duplica). Devuelve el id.
  Future<String> reportar({
    required String id,
    required String trasladoId,
    required String motivoId,
    String? nota,
    UbicacionEntity? ubicacion,
    DateTime? fechaReporte,
  });

  /// El conductor cambia el mensaje y/o la nota de su incidencia sin resolver.
  /// La versión anterior queda guardada y coordinación recibe un aviso.
  Future<void> actualizarPorConductor({
    required String incidenciaId,
    required String motivoId,
    String? nota,
  });

  /// El conductor cierra su incidencia porque ha localizado al paciente
  Future<void> cerrarPorConductor(String incidenciaId);

  // ───────────── Coordinación ─────────────

  /// Aplica la decisión de coordinación de forma atómica y avisa al conductor
  Future<void> resolver({
    required String incidenciaId,
    required ResolucionIncidenciaTraslado resolucion,
    String? mensaje,
    bool incluirVuelta = false,
    String? nuevaHora,
  });

  /// Coordinación registra una incidencia (p. ej. aviso telefónico).
  /// [id] lo genera el cliente. Queda pendiente para gestionarla con [resolver].
  Future<String> registrarPorCoordinacion({
    required String id,
    required String trasladoId,
    required String motivoId,
    String? nota,
  });

  /// Cierra una incidencia como registrada por error (no toca el traslado).
  /// Válido si está pendiente o se resolvió sin cambiar el traslado.
  Future<void> marcarComoError({required String incidenciaId, String? motivo});

  /// Coordinación corrige motivo/nota de una incidencia pendiente
  Future<void> actualizarPorCoordinacion({
    required String incidenciaId,
    required String motivoId,
    String? nota,
  });

  /// Deshace una decisión que cambió el traslado y reabre la incidencia.
  /// Solo restaura los traslados que siguen como los dejó la decisión.
  Future<({int restaurados, int omitidos})> revertir({required String incidenciaId, String? motivo});

  // ───────────── Consultas ─────────────

  /// Incidencias sin resolver (RLS: coordinación ve todas, conductor las suyas)
  Future<List<IncidenciaTrasladoEntity>> getPendientes();

  /// Todas las incidencias de un traslado (más recientes primero)
  Future<List<IncidenciaTrasladoEntity>> getByTraslado(String trasladoId);

  /// Incidencias reportadas en un rango de fechas
  Future<List<IncidenciaTrasladoEntity>> getByRangoFechas({
    required DateTime desde,
    required DateTime hasta,
  });

  /// Stream en tiempo real de incidencias pendientes
  Stream<List<IncidenciaTrasladoEntity>> watchPendientes();

  Future<void> dispose();
}
