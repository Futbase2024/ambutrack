import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/rf_flota_repository.dart';

/// Pass-through a los datasources de vehículos y dotación del core
class RfFlotaRepositoryImpl implements RfFlotaRepository {
  RfFlotaRepositoryImpl()
    : _vehiculos = VehiculoDataSourceFactory.createSupabase(),
      _dotacion = EquipamientoVehiculoDataSourceFactory.createSupabase();

  final VehiculoDataSource _vehiculos;
  final EquipamientoVehiculoDataSource _dotacion;

  @override
  Future<List<VehiculoEntity>> getVehiculos() {
    debugPrint('📦 [RfFlotaRepository] Cargando vehículos');
    return _vehiculos.getAll();
  }

  @override
  Future<VehiculoEntity?> getVehiculo(String id) => _vehiculos.getById(id);

  @override
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId) => _dotacion.getDotacion(vehiculoId);
}
