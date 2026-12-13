import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Incidencias de servicio (conductor → coordinación)
abstract class JtIncidenciasRepository {
  /// Incidencias sin resolver (abiertas y atendidas)
  Future<List<IncidenciaTrasladoEntity>> getPendientes();

  /// Incidencias de un traslado (más recientes primero)
  Future<List<IncidenciaTrasladoEntity>> getByTraslado(String trasladoId);

  /// Decisión de coordinación (RPC `fn_resolver_incidencia_traslado`)
  Future<void> resolver({
    required String incidenciaId,
    required ResolucionIncidenciaTraslado resolucion,
    String? mensaje,
    bool incluirVuelta = false,
    String? nuevaHora,
  });
}
