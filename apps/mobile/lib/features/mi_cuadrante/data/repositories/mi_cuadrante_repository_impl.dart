import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/mi_cuadrante_repository.dart';

/// Implementación pass-through de [MiCuadranteRepository]
class MiCuadranteRepositoryImpl implements MiCuadranteRepository {
  MiCuadranteRepositoryImpl()
      : _turnos = TurnoDataSourceFactory.createSupabase(),
        _fichajes = RegistroHorarioDataSourceFactory.createSupabase(),
        _inicios = InicioTurnoDataSourceFactory.createSupabase(),
        _ausencias = AusenciaDataSourceFactory.createSupabase(),
        _vacaciones = VacacionesDataSourceFactory.createSupabase(),
        _tiposAusencia = TipoAusenciaDataSourceFactory.createSupabase(),
        _festivos = ExcepcionesFestivosDataSourceFactory.createSupabase();

  final TurnoDataSource _turnos;
  final RegistroHorarioDataSource _fichajes;
  final InicioTurnoDataSource _inicios;
  final AusenciaDataSource _ausencias;
  final VacacionesDataSource _vacaciones;
  final TipoAusenciaDataSource _tiposAusencia;
  final ExcepcionesFestivosDataSource _festivos;

  @override
  Future<List<TurnoEntity>> getMisTurnos(String idPersonal, {required DateTime desde}) {
    debugPrint('📦 [MiCuadranteRepository] Turnos de $idPersonal desde $desde');
    return _turnos.getByPersonal(idPersonal, desde: desde);
  }

  @override
  Future<List<RegistroHorarioEntity>> getMisFichajes(
    String idPersonal, {
    required DateTime desde,
    required DateTime hasta,
  }) {
    debugPrint('📦 [MiCuadranteRepository] Fichajes de $idPersonal entre $desde y $hasta');
    return _fichajes.getByPersonalIdAndDateRange(idPersonal, desde, hasta);
  }

  @override
  Future<List<InicioTurnoEntity>> getMisIniciosTurno(
    String idPersonal, {
    required DateTime desde,
    required DateTime hasta,
  }) {
    debugPrint('📦 [MiCuadranteRepository] Inicios de turno de $idPersonal entre $desde y $hasta');
    return _inicios.getByPersonal(personalId: idPersonal, desde: desde, hasta: hasta);
  }

  @override
  Future<List<AusenciaEntity>> getMisAusencias(String idPersonal) {
    debugPrint('📦 [MiCuadranteRepository] Ausencias de $idPersonal');
    return _ausencias.getByPersonal(idPersonal);
  }

  @override
  Future<List<VacacionesEntity>> getMisVacaciones(String idPersonal) {
    debugPrint('📦 [MiCuadranteRepository] Vacaciones de $idPersonal');
    return _vacaciones.getByPersonalId(idPersonal);
  }

  @override
  Future<List<TipoAusenciaEntity>> getTiposAusencia() {
    debugPrint('📦 [MiCuadranteRepository] Tipos de ausencia');
    return _tiposAusencia.getAll();
  }

  @override
  Future<List<ExcepcionFestivoEntity>> getFestivos() {
    debugPrint('📦 [MiCuadranteRepository] Festivos');
    return _festivos.getActivas();
  }
}
