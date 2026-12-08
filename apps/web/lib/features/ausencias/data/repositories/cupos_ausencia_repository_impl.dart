import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repositories/cupos_ausencia_repository.dart';

/// Implementación pass-through de [CuposAusenciaRepository]
@LazySingleton(as: CuposAusenciaRepository)
class CuposAusenciaRepositoryImpl implements CuposAusenciaRepository {
  CuposAusenciaRepositoryImpl() : _dataSource = CuposAusenciaDataSourceFactory.createSupabase();

  final CuposAusenciaDataSource _dataSource;

  @override
  Future<List<SaldoAusenciaEntity>> getSaldos({required String personalId, required int anio}) {
    debugPrint('📦 CuposAusenciaRepository: saldos de $personalId ($anio)');
    return _dataSource.getSaldos(personalId: personalId, anio: anio);
  }

  @override
  Future<CupoAusenciaPersonalEntity> guardarCupo(CupoAusenciaPersonalEntity cupo) {
    debugPrint('📦 CuposAusenciaRepository: guardando cupo ${cupo.idTipoAusencia} (${cupo.anio})');
    return _dataSource.guardarCupo(cupo);
  }

  @override
  Future<void> eliminarCupo({required String personalId, required String idTipoAusencia, required int anio}) {
    debugPrint('📦 CuposAusenciaRepository: restableciendo cupo $idTipoAusencia ($anio)');
    return _dataSource.eliminarCupo(personalId: personalId, idTipoAusencia: idTipoAusencia, anio: anio);
  }
}
