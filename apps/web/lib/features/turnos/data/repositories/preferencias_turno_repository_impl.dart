import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/preferencias_turno_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Pass-through a [PreferenciasTurnoDataSource]
@LazySingleton(as: PreferenciasTurnoRepository)
class PreferenciasTurnoRepositoryImpl implements PreferenciasTurnoRepository {
  PreferenciasTurnoRepositoryImpl() : _dataSource = PreferenciasTurnoDataSourceFactory.createSupabase();

  final PreferenciasTurnoDataSource _dataSource;

  @override
  Future<List<PreferenciaTurnoEntity>> getAll() async {
    debugPrint('📦 PreferenciasTurnoRepository: cargando todas');
    return _dataSource.getAll();
  }

  @override
  Future<PreferenciaTurnoEntity?> getByPersonal(String personalId) => _dataSource.getByPersonal(personalId);

  @override
  Future<PreferenciaTurnoEntity> save(PreferenciaTurnoEntity preferencia) => _dataSource.save(preferencia);

  @override
  Future<void> deleteByPersonal(String personalId) => _dataSource.deleteByPersonal(personalId);
}
