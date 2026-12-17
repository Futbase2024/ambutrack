import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/storage_url.dart';
import '../../domain/repositories/jm_flota_repository.dart';

/// Pass-through a los datasources de vehículos y alertas de mantenimiento del core
class JmFlotaRepositoryImpl implements JmFlotaRepository {
  JmFlotaRepositoryImpl()
    : _vehiculos = VehiculoDataSourceFactory.createSupabase(),
      _alertas = AlertasMantenimientoDataSourceFactory.createSupabase(),
      _checklists = ChecklistVehiculoDataSourceFactory.createSupabase(),
      _dotacion = EquipamientoVehiculoDataSourceFactory.createSupabase(),
      _mantenimientos = MantenimientoDataSourceFactory.createSupabase(),
      _documentos = DocumentacionVehiculosDataSourceFactory.createDocumentacionVehiculo(),
      _itv = ItvRevisionDataSourceFactory.createSupabase();

  final VehiculoDataSource _vehiculos;
  final AlertasMantenimientoDataSource _alertas;
  final ChecklistVehiculoDataSource _checklists;
  final EquipamientoVehiculoDataSource _dotacion;
  final MantenimientoDataSource _mantenimientos;
  final DocumentacionVehiculoDataSource _documentos;
  final ItvRevisionDataSource _itv;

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
  Future<void> marcarAlertaVista(String id) {
    debugPrint('📦 [JmFlotaRepository] Alerta $id → vista');
    return _alertas.marcarVista(id);
  }

  @override
  Future<void> posponerAlerta(String id, DateTime hasta) {
    debugPrint('📦 [JmFlotaRepository] Alerta $id → pospuesta hasta $hasta');
    return _alertas.posponer(id, hasta);
  }

  @override
  Future<void> reactivarAlerta(String id) {
    debugPrint('📦 [JmFlotaRepository] Alerta $id → reactivada');
    return _alertas.reactivar(id);
  }

  @override
  Future<void> guardarNotaAlerta(String id, String? nota) {
    debugPrint('📦 [JmFlotaRepository] Alerta $id → nota');
    return _alertas.guardarNota(id, nota);
  }

  @override
  Future<MantenimientoEntity?> getMantenimiento(String id) => _mantenimientos.getById(id);

  @override
  Future<MantenimientoEntity> updateMantenimiento(MantenimientoEntity mantenimiento) {
    debugPrint('📦 [JmFlotaRepository] Actualizando mantenimiento ${mantenimiento.id}');
    return _mantenimientos.update(mantenimiento);
  }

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

  @override
  Future<List<DocumentacionVehiculoEntity>> getDocumentos(String vehiculoId) {
    debugPrint('📦 [JmFlotaRepository] Cargando documentación de $vehiculoId');
    return _documentos.getByVehiculo(vehiculoId);
  }

  @override
  Future<List<ItvRevisionEntity>> getItvRevisiones(String vehiculoId) => _itv.getByVehiculo(vehiculoId);

  @override
  Future<String> urlDocumento(String url) => StorageUrl.accesible(url);
}
