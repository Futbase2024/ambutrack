import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Incidencias de servicio reportadas por los conductores (vista de coordinación)
abstract class IncidenciasServicioRepository {
  /// Pendientes (abiertas y atendidas) con el traslado y el paciente embebidos
  Future<List<IncidenciaTrasladoEntity>> getPendientes();

  /// Pendientes en tiempo real
  Stream<List<IncidenciaTrasladoEntity>> watchPendientes();

  /// Reportadas en el rango (para ver las resueltas del día)
  Future<List<IncidenciaTrasladoEntity>> getByRangoFechas({required DateTime desde, required DateTime hasta});

  /// Historial completo de incidencias de un traslado (más recientes primero)
  Future<List<IncidenciaTrasladoEntity>> getByTraslado(String trasladoId);

  /// Aplica la decisión de coordinación (atómica) y avisa al conductor
  Future<void> resolver({
    required String incidenciaId,
    required ResolucionIncidenciaTraslado resolucion,
    String? mensaje,
    bool incluirVuelta = false,
    String? nuevaHora,
  });

  // Catálogo de mensajes predefinidos (tabla maestra)
  Future<List<MotivoIncidenciaTrasladoEntity>> getMotivos();

  Future<MotivoIncidenciaTrasladoEntity> createMotivo(MotivoIncidenciaTrasladoEntity motivo);

  Future<MotivoIncidenciaTrasladoEntity> updateMotivo(MotivoIncidenciaTrasladoEntity motivo);

  Future<void> deleteMotivo(String id);
}
