import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/rf_flota_repository.dart';

/// Pass-through a los datasources de vehículos y dotación del core
class RfFlotaRepositoryImpl implements RfFlotaRepository {
  RfFlotaRepositoryImpl()
    : _vehiculos = VehiculoDataSourceFactory.createSupabase(),
      _dotacion = EquipamientoVehiculoDataSourceFactory.createSupabase(),
      _stock = StockDataSourceFactory.createSupabase(),
      _reposicion = ReposicionDataSourceFactory.createSupabase();

  final VehiculoDataSource _vehiculos;
  final EquipamientoVehiculoDataSource _dotacion;
  final StockDataSource _stock;
  final ReposicionDataSource _reposicion;

  @override
  Future<List<VehiculoEntity>> getVehiculos() {
    debugPrint('📦 [RfFlotaRepository] Cargando vehículos');
    return _vehiculos.getAll();
  }

  @override
  Future<VehiculoEntity?> getVehiculo(String id) => _vehiculos.getById(id);

  @override
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId) => _dotacion.getDotacion(vehiculoId);

  @override
  Future<List<VehiculoStockResumenEntity>> getResumenDotacion(List<VehiculoEntity> vehiculos) =>
      _stock.getResumenStockVehiculos(vehiculos);

  @override
  Future<List<BotellaOxigenoEntity>> getOxigenoFlota() => _reposicion.getEstadoOxigenoFlota();

  @override
  Future<List<BotellaOxigenoEntity>> getBotellas(String vehiculoId) => _reposicion.getEstadoOxigeno(vehiculoId);
}
