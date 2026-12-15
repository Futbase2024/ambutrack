import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/di/injection.dart';
import '../../../registro_horario/domain/repositories/registro_horario_repository.dart';
import '../../domain/repositories/mi_cuadrante_repository.dart';

/// Implementación pass-through de [MiCuadranteRepository].
///
/// Los fichajes se piden al repositorio de registro horario: sin conexión usa
/// la copia local y suma los fichajes guardados pendientes de enviar.
class MiCuadranteRepositoryImpl implements MiCuadranteRepository {
  MiCuadranteRepositoryImpl({RegistroHorarioRepository? registroHorario})
      : _turnos = TurnoDataSourceFactory.createSupabase(),
        _fichajes = registroHorario ?? getIt<RegistroHorarioRepository>(),
        _inicios = InicioTurnoDataSourceFactory.createSupabase(),
        _ausencias = AusenciaDataSourceFactory.createSupabase(),
        _vacaciones = VacacionesDataSourceFactory.createSupabase(),
        _tiposAusencia = TipoAusenciaDataSourceFactory.createSupabase(),
        _festivos = ExcepcionesFestivosDataSourceFactory.createSupabase(),
        _empresas = EmpresasTenantDataSourceFactory.createSupabase();

  final TurnoDataSource _turnos;
  final RegistroHorarioRepository _fichajes;
  final InicioTurnoDataSource _inicios;
  final AusenciaDataSource _ausencias;
  final VacacionesDataSource _vacaciones;
  final TipoAusenciaDataSource _tiposAusencia;
  final ExcepcionesFestivosDataSource _festivos;
  final EmpresasTenantDataSource _empresas;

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
    return _fichajes.obtenerPorRangoFechas(idPersonal, desde, hasta);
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

  @override
  Future<EmpresaTenantEntity?> getEmpresa(String empresaId) {
    debugPrint('📦 [MiCuadranteRepository] Empresa $empresaId');
    return _empresas.getById(empresaId);
  }
}
