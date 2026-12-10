import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/jm_flota_repository.dart';

/// Pass-through a los datasources de vehículos y alertas de mantenimiento del core
class JmFlotaRepositoryImpl implements JmFlotaRepository {
  JmFlotaRepositoryImpl()
    : _vehiculos = VehiculoDataSourceFactory.createSupabase(),
      _alertas = AlertasMantenimientoDataSourceFactory.createSupabase(),
      _checklists = ChecklistVehiculoDataSourceFactory.createSupabase(),
      _dotacion = EquipamientoVehiculoDataSourceFactory.createSupabase(),
      _mantenimientos = MantenimientoDataSourceFactory.createSupabase();

  final VehiculoDataSource _vehiculos;
  final AlertasMantenimientoDataSource _alertas;
  final ChecklistVehiculoDataSource _checklists;
  final EquipamientoVehiculoDataSource _dotacion;
  final MantenimientoDataSource _mantenimientos;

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

  @override
  Future<ChecklistVehiculoEntity?> getUltimoChecklist(String vehiculoId) async {
    // El datasource filtra por tipo: se pide el último de cada tipo y se queda el más reciente
    final List<ChecklistVehiculoEntity?> ultimos = await Future.wait<ChecklistVehiculoEntity?>(
      TipoChecklist.values.map((TipoChecklist t) => _checklists.getUltimoChecklist(vehiculoId, t)),
    );
    final List<ChecklistVehiculoEntity> hechos = ultimos.whereType<ChecklistVehiculoEntity>().toList()
      ..sort(
        (ChecklistVehiculoEntity a, ChecklistVehiculoEntity b) => b.fechaRealizacion.compareTo(a.fechaRealizacion),
      );
    return hechos.isEmpty ? null : hechos.first;
  }

  @override
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId) => _dotacion.getDotacion(vehiculoId);

  @override
  Future<List<MantenimientoEntity>> getMantenimientos(String vehiculoId) => _mantenimientos.getByVehiculo(vehiculoId);
}
