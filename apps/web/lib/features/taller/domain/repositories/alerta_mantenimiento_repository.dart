import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Repositorio de alertas de mantenimiento de flota (persistentes en BD)
abstract class AlertaMantenimientoRepository {
  /// Recalcula las alertas en el servidor
  Future<void> refrescar();

  /// Alertas abiertas y las resueltas desde [resueltasDesde] (si se indica)
  Future<List<AlertaMantenimientoEntity>> getAll({DateTime? resueltasDesde});

  Future<void> marcarVista(String id);

  Future<void> posponer(String id, DateTime hasta, {String? nota});

  Future<void> reactivar(String id);

  Future<void> guardarNota(String id, String? nota);
}
