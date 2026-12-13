import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/jt_traslados_repository.dart';

/// Pass-through al datasource de traslados del core
class JtTrasladosRepositoryImpl implements JtTrasladosRepository {
  JtTrasladosRepositoryImpl() : _dataSource = TrasladoDataSourceFactory.createSupabase();

  final TrasladoDataSource _dataSource;

  @override
  Future<List<TrasladoEntity>> getByFecha(DateTime fecha) {
    debugPrint('📦 [JtTrasladosRepository] Traslados del $fecha');
    return _dataSource.getByFecha(fecha);
  }

  @override
  Future<TrasladoEntity> getById(String id) => _dataSource.getById(id);

  @override
  Future<List<HistorialEstadoEntity>> getHistorial(String id) => _dataSource.getHistorialEstados(id);

  @override
  Future<TrasladoEntity> asignar({
    required String id,
    required String idConductor,
    required String idVehiculo,
    required String matriculaVehiculo,
  }) {
    debugPrint('📦 [JtTrasladosRepository] Asignando traslado $id');
    return _dataSource.asignarRecursos(
      id: id,
      idConductor: idConductor,
      idVehiculo: idVehiculo,
      matriculaVehiculo: matriculaVehiculo,
    );
  }

  @override
  Future<TrasladoEntity> desasignar(String id) {
    debugPrint('📦 [JtTrasladosRepository] Desasignando traslado $id');
    return _dataSource.desasignarRecursos(id: id);
  }

  @override
  Future<TrasladoEntity> cancelar({required String id, required String motivo, required String usuarioId}) {
    debugPrint('📦 [JtTrasladosRepository] Cancelando traslado $id');
    return _dataSource.update(
      id: id,
      updates: <String, dynamic>{
        'estado': EstadoTraslado.cancelado.value,
        // Hora local (Madrid): la columna no tiene zona
        'fecha_cancelacion': DateTime.now().toIso8601String(),
        'motivo_cancelacion': motivo.length > 100 ? motivo.substring(0, 100) : motivo,
        'observaciones_cancelacion': motivo,
        'usuario_cancelacion': usuarioId,
      },
    );
  }
}
