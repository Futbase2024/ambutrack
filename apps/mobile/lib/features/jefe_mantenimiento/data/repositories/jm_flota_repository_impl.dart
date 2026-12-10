import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/jm_flota_repository.dart';

/// Pass-through a los datasources de vehículos y alertas de mantenimiento del core
class JmFlotaRepositoryImpl implements JmFlotaRepository {
  JmFlotaRepositoryImpl()
    : _vehiculos = VehiculoDataSourceFactory.createSupabase(),
      _alertas = AlertasMantenimientoDataSourceFactory.createSupabase();

  final VehiculoDataSource _vehiculos;
  final AlertasMantenimientoDataSource _alertas;

  @override
  Future<List<VehiculoEntity>> getVehiculos() {
    debugPrint('📦 [JmFlotaRepository] Cargando vehículos');
    return _vehiculos.getAll();
  }

  @override
  Future<VehiculoEntity?> getVehiculo(String id) => _vehiculos.getById(id);

  @override
  Future<VehiculoEntity> updateVehiculo(VehiculoEntity vehiculo) {
    debugPrint('📦 [JmFlotaRepository] Actualizando vehículo ${vehiculo.matricula} → ${vehiculo.estado.name}');
    return _vehiculos.update(vehiculo);
  }

  @override
  Future<void> refrescarAlertas() => _alertas.refrescar();

  @override
  Future<List<AlertaMantenimientoEntity>> getAlertas() => _alertas.getAll();
}
