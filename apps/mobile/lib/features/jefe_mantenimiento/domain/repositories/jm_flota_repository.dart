import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Flota y alertas de mantenimiento para el jefe de mantenimiento
abstract class JmFlotaRepository {
  /// Vehículos de la empresa
  Future<List<VehiculoEntity>> getVehiculos();

  /// Vehículo por ID
  Future<VehiculoEntity?> getVehiculo(String id);

  /// Guarda el vehículo (p. ej. cambio de estado operativo)
  Future<VehiculoEntity> updateVehiculo(VehiculoEntity vehiculo);

  /// Recalcula las alertas en la BD (ITV, seguro, homologación, revisiones...)
  Future<void> refrescarAlertas();

  /// Alertas de mantenimiento abiertas
  Future<List<AlertaMantenimientoEntity>> getAlertas();

  /// Último checklist del vehículo (de cualquier tipo), con sus elementos
  Future<ChecklistVehiculoEntity?> getUltimoChecklist(String vehiculoId);

  /// Dotación (equipamiento y documentación) del vehículo
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId);

  /// Mantenimientos del vehículo
  Future<List<MantenimientoEntity>> getMantenimientos(String vehiculoId);
}
