import 'entities/alerta_mantenimiento_entity.dart';

/// Contrato del datasource de alertas de mantenimiento de flota
abstract class AlertasMantenimientoDataSource {
  /// Recalcula las alertas en la BD (nuevas, actualizadas, resueltas y avisos)
  Future<void> refrescar();

  /// Alertas abiertas y, si [resueltasDesde] no es null, las resueltas desde esa fecha
  Future<List<AlertaMantenimientoEntity>> getAll({DateTime? resueltasDesde});

  /// Marca la alerta como vista (deja de estar pendiente hasta que empeore)
  Future<void> marcarVista(String id);

  /// Pospone la alerta hasta [hasta] (debe ser posterior a hoy)
  Future<void> posponer(String id, DateTime hasta, {String? nota});

  /// Vuelve a dejar la alerta pendiente
  Future<void> reactivar(String id);

  /// Guarda (o borra, si está vacía) la nota de la alerta
  Future<void> guardarNota(String id, String? nota);
}
