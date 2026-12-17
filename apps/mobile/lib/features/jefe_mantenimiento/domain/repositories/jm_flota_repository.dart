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

  /// Marca la alerta como vista (deja de estar pendiente hasta que empeore)
  Future<void> marcarAlertaVista(String id);

  /// Pospone la alerta hasta [hasta] (posterior a hoy)
  Future<void> posponerAlerta(String id, DateTime hasta);

  /// Vuelve a dejar la alerta pendiente
  Future<void> reactivarAlerta(String id);

  /// Guarda (o borra, si está vacía) la nota de la alerta
  Future<void> guardarNotaAlerta(String id, String? nota);

  /// Mantenimiento por ID
  Future<MantenimientoEntity?> getMantenimiento(String id);

  /// Guarda el mantenimiento (p. ej. nueva fecha programada)
  Future<MantenimientoEntity> updateMantenimiento(MantenimientoEntity mantenimiento);

  /// Último checklist del vehículo (de cualquier tipo), con sus elementos
  Future<ChecklistVehiculoEntity?> getUltimoChecklist(String vehiculoId);

  /// Dotación (equipamiento y documentación) del vehículo
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId);

  /// Mantenimientos del vehículo
  Future<List<MantenimientoEntity>> getMantenimientos(String vehiculoId);

  /// Documentos del vehículo (seguros, permisos...), por fecha de vencimiento
  Future<List<DocumentacionVehiculoEntity>> getDocumentos(String vehiculoId);

  /// ITV y revisiones del vehículo
  Future<List<ItvRevisionEntity>> getItvRevisiones(String vehiculoId);

  /// URL que se puede abrir de un documento de Storage (firmada si el bucket es privado)
  Future<String> urlDocumento(String url);
}
