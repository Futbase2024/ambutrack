import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Flota vista por el responsable de farmacia: vehículos y su dotación sanitaria
abstract class RfFlotaRepository {
  /// Vehículos de la empresa
  Future<List<VehiculoEntity>> getVehiculos();

  /// Vehículo por ID
  Future<VehiculoEntity?> getVehiculo(String id);

  /// Dotación (equipamiento y documentación) del vehículo
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId);

  /// Faltas, stock bajo y caducidades de la dotación de cada vehículo (una sola llamada)
  Future<List<VehiculoStockResumenEntity>> getResumenDotacion(List<VehiculoEntity> vehiculos);

  /// Botellas de gas de toda la flota con su última lectura
  Future<List<BotellaOxigenoEntity>> getOxigenoFlota();

  /// Botellas de un vehículo con su última lectura
  Future<List<BotellaOxigenoEntity>> getBotellas(String vehiculoId);
}
