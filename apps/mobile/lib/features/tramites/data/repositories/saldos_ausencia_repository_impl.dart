import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/saldos_ausencia_repository.dart';

/// Pass-through a los datasources de cupos y festivos
class SaldosAusenciaRepositoryImpl implements SaldosAusenciaRepository {
  SaldosAusenciaRepositoryImpl()
      : _cupos = CuposAusenciaDataSourceFactory.createSupabase(),
        _festivos = ExcepcionesFestivosDataSourceFactory.createSupabase();

  final CuposAusenciaDataSource _cupos;
  final ExcepcionesFestivosDataSource _festivos;

  @override
  Future<List<SaldoAusenciaEntity>> getSaldos({int? anio}) {
    debugPrint('📦 SaldosAusenciaRepository: Solicitando saldos...');
    return _cupos.getSaldos(anio: anio);
  }

  @override
  Future<int> diasLaborables(DateTime desde, DateTime hasta) => _cupos.diasLaborables(desde, hasta);

  @override
  Future<List<ExcepcionFestivoEntity>> getFestivos() {
    debugPrint('📦 SaldosAusenciaRepository: Solicitando festivos...');
    return _festivos.getActivas();
  }
}
