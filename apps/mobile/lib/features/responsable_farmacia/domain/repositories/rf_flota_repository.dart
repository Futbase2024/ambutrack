import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Flota vista por el responsable de farmacia: vehículos y su dotación sanitaria
abstract class RfFlotaRepository {
  /// Vehículos de la empresa
  Future<List<VehiculoEntity>> getVehiculos();

  /// Vehículo por ID
  Future<VehiculoEntity?> getVehiculo(String id);

  /// Dotación (equipamiento y documentación) del vehículo
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId);
}
