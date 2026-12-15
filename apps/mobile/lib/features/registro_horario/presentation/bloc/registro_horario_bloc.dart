import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/cronometro_arranque.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../domain/repositories/registro_horario_repository.dart';
import '../../domain/models/datos_inicio_turno.dart';
import '../../domain/repositories/turno_actual_repository.dart';
import '../../domain/services/jornadas_semana.dart';
import '../../domain/services/registrador_inicio_turno.dart';
import '../../domain/services/registro_horario_builder.dart';
import '../../domain/services/turno_app_factory.dart';
import '../../services/avisos_jornada_service.dart';
import '../utils/mensaje_error_inicio_turno.dart';
import 'registro_horario_event.dart';
import 'registro_horario_state.dart';

/// BLoC que maneja el estado de registros horarios
///
/// Gestiona los fichajes de entrada/salida con geolocalización y la
/// resolución del turno en curso (cuadrante o creado desde la app).
class RegistroHorarioBloc
    extends Bloc<RegistroHorarioEvent, RegistroHorarioState> {
  RegistroHorarioBloc({
    required RegistroHorarioRepository registroHorarioRepository,
    required TurnoActualRepository turnoActualRepository,
    required AuthBloc authBloc,
    required AvisosJornadaService avisosJornada,
  })  : _registroRepository = registroHorarioRepository,
        _turnoRepository = turnoActualRepository,
        _authBloc = authBloc,
        _avisosJornada = avisosJornada,
        super(const RegistroHorarioInitial()) {
    on<CargarRegistrosHorario>(_onCargarRegistrosHorario);
    on<FicharEntrada>(_onFicharEntrada);
    on<FicharEntradaSinVehiculo>(_onFicharEntradaSinVehiculo);
    on<FicharSalida>(_onFicharSalida);
    on<RefrescarHistorial>(_onRefrescarHistorial);
    on<ObtenerContextoTurno>(_onObtenerContextoTurno);
    on<CambiarVehiculo>(_onCambiarVehiculo);
  }

  final RegistroHorarioRepository _registroRepository;
  final TurnoActualRepository _turnoRepository;
  final AuthBloc _authBloc;
  final AvisosJornadaService _avisosJornada;

  static const String _sinFichaPersonal =
      'Tu usuario no tiene ficha de personal asociada. Contacta con administración para poder fichar.';

  /// Personal autenticado
  TPersonalEntity? get _personal {
    final AuthState authState = _authBloc.state;
    return authState is AuthAuthenticated ? authState.personal : null;
  }

  /// Personal autenticado; si falta, pide a [AuthBloc] que lo vuelva a buscar
  /// (la ficha pudo enlazarse a la cuenta después de iniciar sesión)
  Future<TPersonalEntity?> _resolverPersonal() async {
    final TPersonalEntity? enMemoria = _personal;
    if (enMemoria != null) {
      return enMemoria;
    }
    final Completer<TPersonalEntity?> resultado = Completer<TPersonalEntity?>();
    _authBloc.add(AuthPersonalRecargaSolicitada(resultado));
    return resultado.future.timeout(const Duration(seconds: 10), onTimeout: () => null);
  }

  Future<void> _onCargarRegistrosHorario(
    CargarRegistrosHorario event,
    Emitter<RegistroHorarioState> emit,
  ) async {
    // El contexto completo incluye registros + turno
    add(const ObtenerContextoTurno());
  }

  /// Inicio de turno: resuelve el turno (cuadrante o app) y ficha entrada
  Future<void> _onFicharEntrada(
    FicharEntrada event,
    Emitter<RegistroHorarioState> emit,
  ) async {
    final TPersonalEntity? personal = await _resolverPersonal();
    if (personal == null) {
      emit(const RegistroHorarioError(_sinFichaPersonal));
      return;
    }

    try {
      emit(const RegistroHorarioFichando());
      final InicioTurnoSeleccion seleccion = event.seleccion;
      final TurnoEntity turno = await _resolverTurno(personal, seleccion);
      debugPrint('🕐 [RegistroHorarioBloc] Turno resuelto: ${turno.id} '
          '(${turno.origen.name}) vehículo ${seleccion.vehiculo.matricula}');

      final RegistroHorarioEntity entrada = await _registroRepository.crear(RegistroHorarioBuilder.nuevo(
        personalId: personal.id,
        tipo: 'entrada',
        latitud: event.latitud,
        longitud: event.longitud,
        precisionGps: event.precisionGps,
        vehiculo: seleccion.vehiculo,
        notas: event.observaciones,
      ));

      final DatosInicioTurno? datos = seleccion.datos;
      final String avisoInicio = datos == null
          ? ''
          : await RegistradorInicioTurno(_turnoRepository, _avisosJornada).registrar(
              personal: personal,
              // La salida elegida en un turno del cuadrante solo afecta a la salida prevista
              turno: seleccion.horaFin == null ? turno : turno.copyWith(horaFin: seleccion.horaFin),
              vehiculo: seleccion.vehiculo,
              registroEntradaId: entrada.id,
              datos: datos,
              latitud: event.latitud,
              longitud: event.longitud,
            );
      final String aviso = turno.pendienteValidacion
          ? '\n\nTu turno se ha creado desde la app y queda pendiente de validar por coordinación.'
          : '';
      emit(RegistroHorarioSuccess(
        'Turno iniciado con el vehículo ${seleccion.vehiculo.matricula}.$aviso$avisoInicio',
      ));
      add(const ObtenerContextoTurno());
    } catch (e) {
      debugPrint('❌ [RegistroHorarioBloc] Error al iniciar turno: $e');
      emit(RegistroHorarioError(mensajeErrorInicioTurno(e)));
    }
  }

  /// Fichaje simple para puestos sin vehículo (jefaturas, administración, coordinación)
  Future<void> _onFicharEntradaSinVehiculo(
    FicharEntradaSinVehiculo event,
    Emitter<RegistroHorarioState> emit,
  ) async {
    final TPersonalEntity? personal = await _resolverPersonal();
    if (personal == null) {
      emit(const RegistroHorarioError(_sinFichaPersonal));
      return;
    }

    try {
      emit(const RegistroHorarioFichando());
      await _registroRepository.crear(RegistroHorarioBuilder.nuevo(
        personalId: personal.id,
        tipo: 'entrada',
        latitud: event.latitud,
        longitud: event.longitud,
        precisionGps: event.precisionGps,
        notas: event.observaciones,
      ));
      emit(RegistroHorarioSuccess('Entrada fichada correctamente.${_avisoSinConexion(personal.id)}'));
      add(const ObtenerContextoTurno());
    } catch (e) {
      debugPrint('❌ [RegistroHorarioBloc] Error al fichar entrada sin vehículo: $e');
      emit(RegistroHorarioError('Error al fichar entrada: $e'));
    }
  }

  /// Devuelve el turno del cuadrante (actualizando vehículo si cambia)
  /// o crea uno nuevo desde la app pendiente de validar.
  Future<TurnoEntity> _resolverTurno(
    TPersonalEntity personal,
    InicioTurnoSeleccion seleccion,
  ) async {
    final TurnoEntity? existente = seleccion.turno;
    if (existente != null) {
      if (existente.idVehiculo == seleccion.vehiculo.id) {
        return existente;
      }
      return _turnoRepository.actualizarTurno(
        existente.copyWith(idVehiculo: seleccion.vehiculo.id),
      );
    }

    final PlantillaTurnoEntity? plantilla = seleccion.plantilla;
    if (plantilla == null) {
      throw StateError('Selecciona el tipo de turno');
    }
    return _turnoRepository.crearTurno(
      TurnoAppFactory.desdePlantilla(personal, plantilla, seleccion.vehiculo.id, horaFin: seleccion.horaFin),
    );
  }

  Future<void> _onFicharSalida(
    FicharSalida event,
    Emitter<RegistroHorarioState> emit,
  ) async {
    final TPersonalEntity? personal = await _resolverPersonal();
    if (personal == null) {
      emit(const RegistroHorarioError(_sinFichaPersonal));
      return;
    }

    final RegistroHorarioState previo = state;
    final DateTime? inicioJornada =
        previo is RegistroHorarioLoadedWithContext ? previo.entradaJornada?.fechaHora : null;

    try {
      emit(const RegistroHorarioFichando());
      // El vehículo sale de la última entrada: si se ficha la salida con
      // horas extra fuera del turno, el turno vigente ya no se encuentra.
      final RegistroHorarioEntity? entrada = await _registroRepository.obtenerUltimo(personal.id);
      final bool hayEntrada = entrada?.tipo.toLowerCase() == 'entrada';
      final VehiculoEntity? vehiculoTurno =
          hayEntrada && entrada?.vehiculoId != null ? null : await _vehiculoDelTurno(personal.id);

      await _registroRepository.crear(RegistroHorarioBuilder.nuevo(
        personalId: personal.id,
        tipo: 'salida',
        latitud: event.latitud,
        longitud: event.longitud,
        precisionGps: event.precisionGps,
        vehiculo: vehiculoTurno,
        vehiculoId: hayEntrada ? entrada?.vehiculoId : null,
        vehiculoMatricula: hayEntrada ? entrada?.vehiculoMatricula : null,
        notas: event.observaciones,
      ));
      await _avisosJornada.cancelar();
      final DateTime? inicio = inicioJornada ?? (hayEntrada ? entrada?.fechaHora : null);
      final String mensaje = inicio != null
          ? 'Jornada finalizada. Tiempo trabajado: ${RegistroHorarioBuilder.duracion(DateTime.now().difference(inicio))}.'
          : 'Salida fichada correctamente';
      emit(RegistroHorarioSuccess(mensaje + _avisoSinConexion(personal.id)));
      add(const ObtenerContextoTurno());
    } catch (e) {
      debugPrint('❌ [RegistroHorarioBloc] Error al fichar salida: $e');
      emit(RegistroHorarioError('Error al fichar salida: $e'));
    }
  }

  Future<void> _onRefrescarHistorial(
    RefrescarHistorial event,
    Emitter<RegistroHorarioState> emit,
  ) async {
    add(const ObtenerContextoTurno());
  }

  /// Cambio de vehículo en turno: salida con el actual, actualiza el
  /// turno y entrada con el nuevo.
  Future<void> _onCambiarVehiculo(
    CambiarVehiculo event,
    Emitter<RegistroHorarioState> emit,
  ) async {
    final TPersonalEntity? personal = await _resolverPersonal();
    if (personal == null) {
      emit(const RegistroHorarioError(_sinFichaPersonal));
      return;
    }

    try {
      emit(const RegistroHorarioFichando());
      final TurnoEntity? turno = await _turnoRepository.obtenerTurnoVigente(personal.id);
      final VehiculoEntity? actual = await _vehiculoPorId(turno?.idVehiculo);
      final VehiculoEntity? nuevo = await _vehiculoPorId(event.nuevoVehiculoId);
      final String notas = event.observaciones ?? notaCambioVehiculo;

      await _registroRepository.crear(RegistroHorarioBuilder.nuevo(
        personalId: personal.id,
        tipo: 'salida',
        latitud: event.latitud,
        longitud: event.longitud,
        precisionGps: event.precisionGps,
        vehiculo: actual,
        notas: notas,
      ));

      if (turno != null) {
        await _turnoRepository.actualizarTurno(
          turno.copyWith(idVehiculo: event.nuevoVehiculoId),
        );
      }

      await _registroRepository.crear(RegistroHorarioBuilder.nuevo(
        personalId: personal.id,
        tipo: 'entrada',
        latitud: event.latitud,
        longitud: event.longitud,
        precisionGps: event.precisionGps,
        vehiculo: nuevo,
        notas: notas,
      ));

      emit(RegistroHorarioSuccess(
        'Vehículo cambiado: ${actual?.matricula ?? 'N/A'} → ${nuevo?.matricula ?? 'N/A'}',
      ));
      add(const ObtenerContextoTurno());
    } catch (e) {
      debugPrint('❌ [RegistroHorarioBloc] Error al cambiar vehículo: $e');
      emit(RegistroHorarioError('Error al cambiar vehículo: $e'));
    }
  }

  /// Carga registros + vehículo, compañero y próximo turno
  Future<void> _onObtenerContextoTurno(
    ObtenerContextoTurno event,
    Emitter<RegistroHorarioState> emit,
  ) async {
    CronometroArranque.marca('Turno: inicio de carga del contexto');
    final TPersonalEntity? personal = await _resolverPersonal();
    if (personal == null) {
      emit(const RegistroHorarioError(_sinFichaPersonal));
      return;
    }

    try {
      // Consultas independientes en paralelo (antes, ~9 viajes a Supabase en serie)
      final List<Object?> r = await Future.wait<Object?>(<Future<Object?>>[
        _registroRepository.obtenerUltimo(personal.id),
        _registroRepository.obtenerPorPersonal(personal.id, limit: 10),
        _vehiculoYCompanero(personal.id),
        _proximoTurno(personal.id),
        _finPrevisto(personal.id),
        _registroRepository.obtenerPorRangoFechas(
          personal.id,
          JornadasSemana.inicioSemana(DateTime.now()).subtract(const Duration(days: 1)),
          DateTime.now().add(const Duration(minutes: 1)),
        ),
      ]);
      final RegistroHorarioEntity? ultimo = r[0] as RegistroHorarioEntity?;
      final (VehiculoEntity?, PersonalContexto?) vehiculo = r[2]! as (VehiculoEntity?, PersonalContexto?);

      emit(RegistroHorarioLoadedWithContext(
        ultimoRegistro: ultimo,
        historial: r[1]! as List<RegistroHorarioEntity>,
        estadoActual: _estadoActual(ultimo),
        vehiculo: vehiculo.$1,
        companero: vehiculo.$2,
        proximoTurno: r[3] as TurnoContexto?,
        finPrevisto: r[4] as DateTime?,
        fichajesSemana: r[5]! as List<RegistroHorarioEntity>,
      ));
      CronometroArranque.marca('Turno: contexto cargado');
    } catch (e) {
      debugPrint('❌ [RegistroHorarioBloc] Error al obtener contexto: $e');
      emit(RegistroHorarioError('Error al obtener contexto: $e'));
    }
  }

  /// Texto extra si el fichaje se ha quedado en el móvil por falta de red
  String _avisoSinConexion(String personalId) => _registroRepository.pendientesDeEnvio(personalId) > 0
      ? '\n\nSin conexión: el fichaje se ha guardado en el móvil con su hora real y se enviará '
          'automáticamente al recuperar la cobertura.'
      : '';

  EstadoFichaje _estadoActual(RegistroHorarioEntity? ultimo) {
    return ultimo?.tipo.toLowerCase() == 'entrada'
        ? EstadoFichaje.dentro
        : EstadoFichaje.fuera;
  }

  /// Vehículo del turno vigente (null si no hay turno o vehículo)
  Future<VehiculoEntity?> _vehiculoDelTurno(String personalId) async {
    try {
      final TurnoEntity? turno = await _turnoRepository.obtenerTurnoVigente(personalId);
      return await _vehiculoPorId(turno?.idVehiculo);
    } catch (e) {
      debugPrint('⚠️ [RegistroHorarioBloc] Sin vehículo de turno: $e');
      return null;
    }
  }

  /// Vehículo del turno y compañero (encadenados: el compañero depende del vehículo)
  Future<(VehiculoEntity?, PersonalContexto?)> _vehiculoYCompanero(String personalId) async {
    final VehiculoEntity? vehiculo = await _vehiculoDelTurno(personalId);
    return (vehiculo, await _companero(vehiculo, personalId));
  }

  Future<VehiculoEntity?> _vehiculoPorId(String? id) async {
    if (id == null || id.isEmpty) {
      return null;
    }
    return _turnoRepository.obtenerVehiculo(id);
  }

  Future<PersonalContexto?> _companero(VehiculoEntity? vehiculo, String personalId) async {
    if (vehiculo == null) {
      return null;
    }
    try {
      final List<TurnoEntity> companeros = await _turnoRepository.obtenerCompaneros(
        idVehiculo: vehiculo.id,
        idPersonalExcluido: personalId,
      );
      if (companeros.isEmpty) {
        return null;
      }
      final TurnoEntity c = companeros.first;
      return PersonalContexto(id: c.idPersonal, nombre: c.nombrePersonal, categoria: c.categoriaPersonal);
    } catch (e) {
      debugPrint('⚠️ [RegistroHorarioBloc] No se pudo obtener compañero: $e');
      return null;
    }
  }

  Future<DateTime?> _finPrevisto(String personalId) async {
    try {
      return (await _turnoRepository.obtenerInicioAbierto(personalId))?.finPrevisto;
    } catch (e) {
      debugPrint('⚠️ [RegistroHorarioBloc] Sin hora de salida prevista: $e');
      return null;
    }
  }

  Future<TurnoContexto?> _proximoTurno(String personalId) async {
    try {
      final TurnoEntity? turno = await _turnoRepository.obtenerProximoTurno(personalId);
      return turno == null
          ? null
          : TurnoContexto(fecha: turno.inicioReal, turno: turno.tipoTurno.nombre);
    } catch (e) {
      debugPrint('⚠️ [RegistroHorarioBloc] No se pudo obtener próximo turno: $e');
      return null;
    }
  }
}
