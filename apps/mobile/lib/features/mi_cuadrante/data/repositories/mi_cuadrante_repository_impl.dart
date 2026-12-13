import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/mi_cuadrante_repository.dart';

/// Implementación pass-through de [MiCuadranteRepository]
class MiCuadranteRepositoryImpl implements MiCuadranteRepository {
  MiCuadranteRepositoryImpl() : _dataSource = TurnoDataSourceFactory.createSupabase();

  final TurnoDataSource _dataSource;

  @override
  Future<List<TurnoEntity>> getMisTurnos(String idPersonal, {required DateTime desde}) {
    debugPrint('📦 [MiCuadranteRepository] Turnos de $idPersonal desde $desde');
    return _dataSource.getByPersonal(idPersonal, desde: desde);
  }
}
