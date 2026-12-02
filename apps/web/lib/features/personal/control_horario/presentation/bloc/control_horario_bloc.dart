import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_calculator.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/repositories/control_horario_repository.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/bloc/control_horario_event.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/bloc/control_horario_state.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/personal_repository.dart';
import 'package:ambutrack_web/features/personal/horarios/domain/repositories/registro_horario_repository.dart';
import 'package:ambutrack_web/features/turnos/data/services/indisponibilidad_personal_loader.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/turnos_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Control horario: jornadas reales frente a turnos, incidencias y correcciones auditadas
class ControlHorarioBloc extends Bloc<ControlHorarioEvent, ControlHorarioState> {
  ControlHorarioBloc({
    required PersonalRepository personalRepository,
    required TurnosRepository turnosRepository,
    required RegistroHorarioRepository fichajesRepository,
    required ControlHorarioRepository controlHorarioRepository,
    IndisponibilidadPersonalLoader? indisponibilidadLoader,
  }) : _personal = personalRepository,
       _turnos = turnosRepository,
       _fichajes = fichajesRepository,
       _acciones = controlHorarioRepository,
       _indisponibilidad = indisponibilidadLoader ?? IndisponibilidadPersonalLoader(),
       super(const ControlHorarioState()) {
    on<ControlHorarioCargaSolicitada>(_onCarga);
    on<ControlHorarioRefrescado>(_onRefrescar);
    on<ControlHorarioFichajeAnadido>(_onAnadir);
    on<ControlHorarioFichajeAnulado>(_onAnular);
    on<ControlHorarioIncidenciaResuelta>(_onResolver);
  }

  final PersonalRepository _personal;
  final TurnosRepository _turnos;
  final RegistroHorarioRepository _fichajes;
  final ControlHorarioRepository _acciones;
  final IndisponibilidadPersonalLoader _indisponibilidad;

  List<PersonalEntity>? _cachePersonal;

  Future<void> _onCarga(ControlHorarioCargaSolicitada e, Emitter<ControlHorarioState> emit) =>
      _cargar(emit, e.desde, e.hasta);

  Future<void> _onRefrescar(ControlHorarioRefrescado e, Emitter<ControlHorarioState> emit) async {
    final DateTime? d = state.desde;
    final DateTime? h = state.hasta;
    if (d != null && h != null) {
      await _cargar(emit, d, h);
    }
  }

  Future<void> _cargar(Emitter<ControlHorarioState> emit, DateTime desde, DateTime hasta) async {
    emit(state.copyWith(status: ControlHorarioStatus.cargando, desde: desde, hasta: hasta));
    try {
      // Margen de un día por las noches que cruzan la medianoche
      final DateTime antes = DateTime(desde.year, desde.month, desde.day - 1);
      final DateTime despues = DateTime(hasta.year, hasta.month, hasta.day + 2);
      final Future<List<PersonalEntity>> personal = _cachePersonal != null
          ? Future<List<PersonalEntity>>.value(_cachePersonal)
          : _personal.getAll();
      final List<Object> datos = await Future.wait<Object>(<Future<Object>>[
        personal,
        _turnos.getByDateRange(startDate: desde, endDate: DateTime(hasta.year, hasta.month, hasta.day + 1)),
        _fichajes.getByDateRange(antes, despues),
        _cargarPeriodos(desde, hasta),
        _acciones.getAcciones(desde: desde, hasta: hasta),
      ]);
      _cachePersonal = datos[0] as List<PersonalEntity>;
      final DateTime inicio = DateTime.now();
      final ControlHorarioPeriodo periodo = JornadaCalculator.calcular(
        JornadaInput(
          desde: desde,
          hasta: hasta,
          personal: _cachePersonal!,
          turnos: datos[1] as List<TurnoEntity>,
          fichajes: datos[2] as List<RegistroHorarioEntity>,
          periodos: datos[3] as List<PeriodoIndisponibilidad>,
          acciones: datos[4] as List<ControlHorarioAccionEntity>,
        ),
      );
      debugPrint(
        '⏱️ ControlHorario: ${periodo.jornadas.length} jornadas, ${periodo.incidenciasPendientes} incidencias '
        '(${DateTime.now().difference(inicio).inMilliseconds} ms)',
      );
      emit(state.copyWith(status: ControlHorarioStatus.listo, periodo: periodo));
    } catch (err) {
      debugPrint('❌ ControlHorarioBloc: $err');
      emit(state.copyWith(status: ControlHorarioStatus.error, error: err.toString()));
    }
  }

  Future<List<PeriodoIndisponibilidad>> _cargarPeriodos(DateTime desde, DateTime hasta) async {
    try {
      return await _indisponibilidad.cargarEnRango(desde: desde, hasta: hasta);
    } catch (err) {
      debugPrint('⚠️ ControlHorarioBloc: sin ausencias/vacaciones ($err)');
      return <PeriodoIndisponibilidad>[];
    }
  }

  Future<void> _onAnadir(ControlHorarioFichajeAnadido e, Emitter<ControlHorarioState> emit) {
    return _operacion(emit, 'Fichaje añadido', () async {
      final RegistroHorarioEntity registro = await _fichajes.registrarManual(
        personalId: e.jornada.personal.id,
        nombrePersonal: e.jornada.personal.nombreCompleto.toUpperCase(),
        tipo: e.tipo,
        fechaHora: e.fechaHora,
        usuarioManualId: e.usuario.id,
        notas: 'Corrección: ${e.motivo}',
      );
      await _acciones.registrarAccion(
        ControlHorarioAccionEntity(
          id: '',
          personalId: e.jornada.personal.id,
          fecha: e.jornada.fecha,
          accion: AccionControlHorario.correccionAlta,
          motivo: e.motivo,
          registroId: registro.id,
          datos: <String, dynamic>{'tipo': e.tipo, 'fecha_hora': e.fechaHora.toUtc().toIso8601String()},
          usuarioNombre: e.usuario.nombre,
        ),
      );
    });
  }

  Future<void> _onAnular(ControlHorarioFichajeAnulado e, Emitter<ControlHorarioState> emit) {
    return _operacion(emit, 'Fichaje anulado', () async {
      await _fichajes.anular(e.registro.id);
      await _acciones.registrarAccion(
        ControlHorarioAccionEntity(
          id: '',
          personalId: e.jornada.personal.id,
          fecha: e.jornada.fecha,
          accion: AccionControlHorario.correccionAnulacion,
          motivo: e.motivo,
          registroId: e.registro.id,
          datos: <String, dynamic>{
            'tipo': e.registro.tipo,
            'fecha_hora': e.registro.fechaHora.toUtc().toIso8601String(),
          },
          usuarioNombre: e.usuario.nombre,
        ),
      );
    });
  }

  Future<void> _onResolver(ControlHorarioIncidenciaResuelta e, Emitter<ControlHorarioState> emit) {
    final String texto = e.accion == AccionControlHorario.justificada
        ? 'Incidencia justificada'
        : 'Incidencia descartada';
    return _operacion(emit, texto, () async {
      await _acciones.registrarAccion(
        ControlHorarioAccionEntity(
          id: '',
          personalId: e.jornada.personal.id,
          fecha: e.jornada.fecha,
          accion: e.accion,
          motivo: e.motivo,
          tipoIncidencia: e.tipo.valor,
          usuarioNombre: e.usuario.nombre,
        ),
      );
    });
  }

  /// Ejecuta una corrección y recalcula; el diálogo escucha `operacion`
  Future<void> _operacion(Emitter<ControlHorarioState> emit, String ok, Future<void> Function() accion) async {
    emit(state.copyWith(status: state.status, operacion: OperacionStatus.guardando));
    try {
      await accion();
      final DateTime? d = state.desde;
      final DateTime? h = state.hasta;
      if (d != null && h != null) {
        await _cargar(emit, d, h);
      }
      emit(state.copyWith(operacion: OperacionStatus.ok, operacionMensaje: ok));
    } catch (err) {
      debugPrint('❌ ControlHorarioBloc: error en corrección: $err');
      emit(state.copyWith(operacion: OperacionStatus.error, operacionMensaje: err.toString()));
    }
  }
}
