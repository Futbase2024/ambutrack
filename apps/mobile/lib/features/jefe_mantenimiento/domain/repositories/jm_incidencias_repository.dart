import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Incidencias de vehículo vistas por el jefe de mantenimiento
abstract class JmIncidenciasRepository {
  /// Todas las incidencias de la empresa (más recientes primero)
  Future<List<IncidenciaVehiculoEntity>> getAll();

  /// Incidencia por ID
  Future<IncidenciaVehiculoEntity> getById(String id);

  /// Incidencias de un vehículo
  Future<List<IncidenciaVehiculoEntity>> getByVehiculoId(String vehiculoId);

  /// Guarda cambios (estado, solución aplicada...)
  Future<IncidenciaVehiculoEntity> update(IncidenciaVehiculoEntity incidencia);

  /// URL firmada temporal de una foto guardada en `fotos_urls`
  Future<String> getUrlFoto(String path);

  /// Línea de tiempo de estados (quién y cuándo), más antiguo primero
  Future<List<CambioEstadoIncidenciaEntity>> getHistorial(String id);
}
