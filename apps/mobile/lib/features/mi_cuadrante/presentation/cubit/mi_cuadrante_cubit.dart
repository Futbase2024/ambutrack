import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_pdf/ambutrack_pdf.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/mi_cuadrante_repository.dart';
import 'mi_cuadrante_agenda.dart';
import 'mi_cuadrante_guardias.dart';
import 'mi_cuadrante_jornada.dart';
import 'mi_cuadrante_state.dart';

/// Turnos del trabajador por semana, mes o año.
///
/// La consulta devuelve todo lo que empieza a partir de `desde`, así que se
/// guarda lo cargado y solo se vuelve a pedir al ir a un periodo anterior.
class MiCuadranteCubit extends Cubit<MiCuadranteState> {
  MiCuadranteCubit(this._repository, {required this.idPersonal, DateTime Function()? ahora})
      : _ahora = ahora ?? DateTime.now,
        super(MiCuadranteState(ancla: soloDia((ahora ?? DateTime.now)())));

  final MiCuadranteRepository _repository;
  final String idPersonal;
  final DateTime Function() _ahora;

  List<TurnoEntity> _todos = const <TurnoEntity>[];
  /// null = no se pudieron cargar los fichajes (no se avisa de "sin fichaje")
  List<RegistroHorarioEntity>? _registros;
  Map<String, InicioTurnoEntity> _inicios = const <String, InicioTurnoEntity>{};
  List<PeriodoAusencia> _ausencias = const <PeriodoAusencia>[];
  List<FestivoCalendario> _festivos = const <FestivoCalendario>[];
  DateTime? _cargadoDesde;

  /// Recarga desde el servidor el periodo visible (pull-to-refresh / reintentar)
  Future<void> cargar() => _mostrar(state.vista, state.ancla, forzar: true);

  Future<void> cambiarVista(VistaCuadrante vista) => _mostrar(vista, state.ancla);

  Future<void> anterior() => _mostrar(state.vista, desplazar(state.vista, state.ancla, -1));

  Future<void> siguiente() => _mostrar(state.vista, desplazar(state.vista, state.ancla, 1));

  Future<void> irAHoy() => _mostrar(state.vista, soloDia(_ahora()));

  /// Desde la vista anual: abrir un mes concreto
  Future<void> verMes(DateTime mes) => _mostrar(VistaCuadrante.mes, DateTime(mes.year, mes.month));

  Future<void> _mostrar(VistaCuadrante vista, DateTime ancla, {bool forzar = false}) async {
    final RangoCuadrante rango = rangoDe(vista, ancla);
    final DateTime? cargado = _cargadoDesde;
    if (!forzar && cargado != null && !rango.desde.isBefore(cargado)) {
      _emitirPeriodo(vista, ancla, rango);
      return;
    }
    emit(state.copyWith(status: MiCuadranteStatus.cargando, vista: vista, ancla: ancla));
    try {
      final Future<List<RegistroHorarioEntity>?> registros = _cargarFichajes(rango.desde);
      final Future<Map<String, InicioTurnoEntity>> inicios = _cargarInicios(rango.desde);
      final Future<List<PeriodoAusencia>> ausencias = _cargarAusencias();
      final Future<List<FestivoCalendario>> festivos = _cargarFestivos();
      final List<TurnoEntity> turnos = await _repository.getMisTurnos(idPersonal, desde: rango.desde);
      _registros = await registros;
      _inicios = await inicios;
      _ausencias = await ausencias;
      _festivos = await festivos;
      _todos = List<TurnoEntity>.of(turnos)
        ..sort((TurnoEntity a, TurnoEntity b) => a.inicioReal.compareTo(b.inicioReal));
      _cargadoDesde = rango.desde;
      _emitirPeriodo(vista, ancla, rango);
    } catch (e) {
      debugPrint('❌ [MiCuadranteCubit] Error al cargar turnos: $e');
      emit(state.copyWith(status: MiCuadranteStatus.error, error: 'No se pudieron cargar tus turnos.'));
    }
  }

  /// Fichajes desde [desde] hasta ahora. Si fallan (null), el cuadrante se muestra igual
  Future<List<RegistroHorarioEntity>?> _cargarFichajes(DateTime desde) async {
    final DateTime ahora = _ahora();
    if (desde.isAfter(ahora)) {
      return const <RegistroHorarioEntity>[];
    }
    try {
      return await _repository.getMisFichajes(
        idPersonal,
        desde: desde.subtract(margenEntradaAnticipada),
        hasta: ahora,
      );
    } catch (e) {
      debugPrint('⚠️ [MiCuadranteCubit] Sin fichajes: $e');
      return null;
    }
  }

  /// Inicios de turno (vehículo, compañero y salida declarada) por fichaje de entrada
  Future<Map<String, InicioTurnoEntity>> _cargarInicios(DateTime desde) async {
    final DateTime ahora = _ahora();
    if (desde.isAfter(ahora)) {
      return const <String, InicioTurnoEntity>{};
    }
    try {
      final List<InicioTurnoEntity> inicios = await _repository.getMisIniciosTurno(
        idPersonal,
        desde: desde.subtract(margenEntradaAnticipada),
        hasta: ahora,
      );
      return iniciosPorEntrada(inicios);
    } catch (e) {
      debugPrint('⚠️ [MiCuadranteCubit] Sin inicios de turno: $e');
      return const <String, InicioTurnoEntity>{};
    }
  }

  /// Ausencias y vacaciones aprobadas. Si fallan, los días libres salen sin motivo
  Future<List<PeriodoAusencia>> _cargarAusencias() async {
    try {
      final (List<AusenciaEntity> ausencias, List<VacacionesEntity> vacaciones, List<TipoAusenciaEntity> tipos) =
          await (
        _repository.getMisAusencias(idPersonal),
        _repository.getMisVacaciones(idPersonal),
        _repository.getTiposAusencia(),
      ).wait;
      return periodosAusencia(ausencias: ausencias, vacaciones: vacaciones, tipos: tipos);
    } catch (e) {
      debugPrint('⚠️ [MiCuadranteCubit] Sin ausencias: $e');
      return const <PeriodoAusencia>[];
    }
  }

  /// Festivos de la empresa. Si fallan, solo sábados y domingos cuentan como guardia
  Future<List<FestivoCalendario>> _cargarFestivos() async {
    try {
      return festivosDe(await _repository.getFestivos());
    } catch (e) {
      debugPrint('⚠️ [MiCuadranteCubit] Sin festivos: $e');
      return const <FestivoCalendario>[];
    }
  }

  /// Cabecera de empresa para el registro de jornada en PDF (vacía si falla)
  Future<EmpresaParte> empresaParaPdf(String? empresaId) async {
    if (empresaId == null) {
      return const EmpresaParte(nombre: '');
    }
    try {
      return await ParteDiarioPdf.empresaDesde(await _repository.getEmpresa(empresaId));
    } catch (e) {
      debugPrint('⚠️ [MiCuadranteCubit] Sin datos de empresa: $e');
      return const EmpresaParte(nombre: '');
    }
  }

  void _emitirPeriodo(VistaCuadrante vista, DateTime ancla, RangoCuadrante rango) {
    final List<TurnoEntity> enRango =
        _todos.where((TurnoEntity t) => rango.contiene(soloDia(t.inicioReal))).toList();
    final List<RegistroHorarioEntity>? registros = _registros;
    final Map<String, FichajeTurno> fichajes = emparejarFichajes(
      enRango,
      registros ?? const <RegistroHorarioEntity>[],
      inicios: _inicios,
    );
    emit(MiCuadranteState(
      status: MiCuadranteStatus.listo,
      vista: vista,
      ancla: ancla,
      turnos: enRango,
      proximo: turnoActualOProximo(_todos, _ahora()),
      fichajes: fichajes,
      sinFichaje: registros == null ? const <String>{} : turnosSinFichaje(enRango, fichajes, _ahora()),
      ausencias: _ausencias,
      festivos: _festivos,
    ));
  }
}
