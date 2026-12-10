import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/jm_incidencias_repository.dart';

/// Pass-through al datasource de incidencias de vehículo del core
class JmIncidenciasRepositoryImpl implements JmIncidenciasRepository {
  JmIncidenciasRepositoryImpl()
    : _dataSource = IncidenciaVehiculoDataSourceFactory.createSupabase(),
      _jefatura = JefaturaMantenimientoDataSourceFactory.createSupabase();

  final IncidenciaVehiculoDataSource _dataSource;
  final JefaturaMantenimientoDataSource _jefatura;

  @override
  Future<List<IncidenciaVehiculoEntity>> getAll() {
    debugPrint('📦 [JmIncidenciasRepository] Cargando incidencias');
    return _dataSource.getAll();
  }

  @override
  Future<IncidenciaVehiculoEntity> getById(String id) => _dataSource.getById(id);

  @override
  Future<List<IncidenciaVehiculoEntity>> getByVehiculoId(String vehiculoId) => _dataSource.getByVehiculoId(vehiculoId);

  @override
  Future<IncidenciaVehiculoEntity> update(IncidenciaVehiculoEntity incidencia) {
    debugPrint('📦 [JmIncidenciasRepository] Actualizando incidencia ${incidencia.id}');
    return _dataSource.update(incidencia);
  }

  @override
  Future<String> getUrlFoto(String path) => _dataSource.getUrlFoto(path);

  @override
  Future<List<CambioEstadoIncidenciaEntity>> getHistorial(String id) => _jefatura.getHistorialIncidencia(id);
}
