import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/jt_incidencias_repository.dart';

/// Pass-through al datasource de incidencias de servicio del core
class JtIncidenciasRepositoryImpl implements JtIncidenciasRepository {
  JtIncidenciasRepositoryImpl() : _dataSource = IncidenciasTrasladoDataSourceFactory.createSupabase();

  final IncidenciasTrasladoDataSource _dataSource;

  @override
  Future<List<IncidenciaTrasladoEntity>> getPendientes() {
    debugPrint('📦 [JtIncidenciasRepository] Cargando incidencias pendientes');
    return _dataSource.getPendientes();
  }

  @override
  Future<List<IncidenciaTrasladoEntity>> getByTraslado(String trasladoId) => _dataSource.getByTraslado(trasladoId);

  @override
  Future<void> resolver({
    required String incidenciaId,
    required ResolucionIncidenciaTraslado resolucion,
    String? mensaje,
    bool incluirVuelta = false,
    String? nuevaHora,
  }) {
    debugPrint('📦 [JtIncidenciasRepository] Resolviendo $incidenciaId → ${resolucion.value}');
    return _dataSource.resolver(
      incidenciaId: incidenciaId,
      resolucion: resolucion,
      mensaje: mensaje,
      incluirVuelta: incluirVuelta,
      nuevaHora: nuevaHora,
    );
  }
}
