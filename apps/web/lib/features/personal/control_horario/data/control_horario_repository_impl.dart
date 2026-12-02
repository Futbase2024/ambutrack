import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/repositories/control_horario_repository.dart';
import 'package:flutter/foundation.dart';

/// Implementación pass-through del repositorio de control horario
class ControlHorarioRepositoryImpl implements ControlHorarioRepository {
  ControlHorarioRepositoryImpl() : _dataSource = ControlHorarioDataSourceFactory.createSupabase();

  final ControlHorarioDataSource _dataSource;

  @override
  Future<List<ControlHorarioAccionEntity>> getAcciones({required DateTime desde, required DateTime hasta}) {
    debugPrint('📦 ControlHorarioRepository: acciones $desde → $hasta');
    return _dataSource.getByRango(desde: desde, hasta: hasta);
  }

  @override
  Future<ControlHorarioAccionEntity> registrarAccion(ControlHorarioAccionEntity accion) {
    debugPrint('📦 ControlHorarioRepository: ${accion.accion.valor} (${accion.personalId})');
    return _dataSource.registrar(accion);
  }
}
