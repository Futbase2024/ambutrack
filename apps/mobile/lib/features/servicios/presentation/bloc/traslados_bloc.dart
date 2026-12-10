import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/realtime/connection_manager.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/traslados_repository.dart';
import 'traslados_event.dart';
import 'traslados_state.dart';

part 'traslados_bloc_realtime.dart';

/// BLoC para gestionar el estado de los traslados
///
/// Los handlers de Realtime (asignaciones, desasignaciones, cambios de estado
/// hechos desde la web) están en `traslados_bloc_realtime.dart`.
class TrasladosBloc extends Bloc<TrasladosEvent, TrasladosState> with _TrasladosRealtime {
  TrasladosBloc(
    this._repository, {
    PacienteDataSource? pacienteDataSource,
    RealtimeConnectionManager? connectionManager,
  })  : _pacienteDataSource = pacienteDataSource ?? PacienteDataSourceFactory.createSupabase(),
        _connectionManager = connectionManager ?? RealtimeConnectionManager(),
        super(const TrasladosInitial()) {
    on<CargarTrasladosActivos>(_onCargarTrasladosActivos);
    on<CargarTraslado>(_onCargarTraslado);
    on<CargarHistoricoTraslados>(_onCargarHistoricoTraslados);
    on<CambiarEstadoTraslado>(_onCambiarEstadoTraslado);
    on<RefrescarTraslados>(_onRefrescarTraslados);
    on<IniciarStreamEventos>(_onIniciarStreamEventos);
    on<EventoTrasladoRecibido>(_onEventoTrasladoRecibido);
  }

  static const String _tag = 'TrasladosBloc';

  @override
  final TrasladosRepository _repository;
  @override
  final RealtimeConnectionManager _connectionManager;
  final PacienteDataSource _pacienteDataSource;

  /// Acceso al ConnectionManager para la UI
  RealtimeConnectionManager get connectionManager => _connectionManager;

  /// Stream de estados de conexión Realtime para la UI
  Stream<RealtimeConnectionState> get connectionState => _connectionManager.connectionState;

  Future<void> _onCargarTrasladosActivos(
    CargarTrasladosActivos event,
    Emitter<TrasladosState> emit,
  ) async {
    try {
      emit(const TrasladosLoading());
      final List<TrasladoEntity> traslados = await _repository.getActivosByIdConductor(event.idConductor);
      emit(TrasladosLoaded(traslados: traslados));
    } catch (e, stackTrace) {
      AppLogger.failOperation('Cargar traslados', e, stackTrace, tag: _tag);
      emit(TrasladosError(ErrorMapper.mensaje(e, accion: 'cargar los servicios')));
    }
  }

  /// Histórico: todos los traslados del conductor en el rango (incluye finalizados)
  Future<void> _onCargarHistoricoTraslados(
    CargarHistoricoTraslados event,
    Emitter<TrasladosState> emit,
  ) async {
    try {
      emit(const TrasladosLoading());
      final List<TrasladoEntity> traslados = await _repository.getByRangoFechas(
        fechaInicio: event.desde,
        fechaFin: event.hasta,
        idConductor: event.idConductor,
      );
      emit(TrasladosLoaded(traslados: traslados));
    } catch (e, stackTrace) {
      AppLogger.failOperation('Cargar histórico de traslados', e, stackTrace, tag: _tag);
      emit(TrasladosError(ErrorMapper.mensaje(e, accion: 'cargar el histórico')));
    }
  }

  /// Carga un traslado específico y su paciente asociado
  Future<void> _onCargarTraslado(
    CargarTraslado event,
    Emitter<TrasladosState> emit,
  ) async {
    final TrasladoEntity? inicial = event.inicial;
    if (inicial != null && state is! TrasladosLoaded) {
      emit(TrasladosLoaded(traslados: <TrasladoEntity>[inicial], trasladoSeleccionado: inicial));
    }
    final TrasladoEntity? anterior = _buscarEnEstado(event.id) ?? inicial;
    try {
      final TrasladoEntity traslado = await _repository.getById(event.id);
      if (_fueRetirado(anterior, traslado)) {
        emit(TrasladoNoDisponible(
          idTraslado: traslado.id,
          traslado: traslado,
          estado: EstadoTraslado.fromValue(traslado.estado),
        ));
        return;
      }
      final PacienteEntity? paciente = await _cargarPaciente(traslado);

      final TrasladosState actual = state;
      if (actual is TrasladosLoaded) {
        final bool enLista = actual.traslados.any((TrasladoEntity t) => t.id == traslado.id);
        emit(actual.copyWith(
          traslados: enLista ? actual.reemplazar(traslado) : <TrasladoEntity>[...actual.traslados, traslado],
          trasladoSeleccionado: traslado,
          pacienteSeleccionado: paciente,
        ));
      } else {
        emit(TrasladosLoaded(
          traslados: <TrasladoEntity>[traslado],
          trasladoSeleccionado: traslado,
          pacienteSeleccionado: paciente,
        ));
      }
    } catch (e, stackTrace) {
      AppLogger.failOperation('Cargar traslado', e, stackTrace, tag: _tag);
      // Borrado o ya no visible para el conductor: no se deja en pantalla
      if (ErrorMapper.esNoEncontrado(e)) {
        emit(TrasladoNoDisponible(idTraslado: event.id, traslado: anterior));
        return;
      }
      // Si ya hay datos en pantalla no se pierden: solo se avisa
      final TrasladosState actual = state;
      final String mensaje = ErrorMapper.mensaje(e, accion: 'cargar el traslado');
      if (actual is TrasladosLoaded && actual.trasladoSeleccionado?.id == event.id) {
        emit(TrasladosAviso(mensaje));
        emit(actual);
      } else {
        emit(TrasladosError(mensaje));
      }
    }
  }

  Future<PacienteEntity?> _cargarPaciente(TrasladoEntity traslado) async {
    final String? idPaciente = traslado.idPaciente;
    if (idPaciente == null) return null;
    try {
      return await _pacienteDataSource.getById(idPaciente);
    } catch (e) {
      debugPrint('⚠️ [TrasladosBloc] No se pudo cargar el paciente: $e');
      return null;
    }
  }

  /// Cambia el estado de un traslado (con cola offline si no hay conexión)
  Future<void> _onCambiarEstadoTraslado(
    CambiarEstadoTraslado event,
    Emitter<TrasladosState> emit,
  ) async {
    final TrasladosState estadoPrevio = state;
    try {
      final TrasladoEntity traslado = _buscarEnEstado(event.idTraslado) ?? await _repository.getById(event.idTraslado);
      final EstadoTraslado estadoAnterior = EstadoTraslado.fromValue(traslado.estado) ?? EstadoTraslado.pendiente;

      emit(CambiandoEstadoTraslado(
        idTraslado: event.idTraslado,
        estadoActual: estadoAnterior,
        estadoNuevo: event.nuevoEstado,
      ));

      final CambioEstadoResultado resultado = await _repository.cambiarEstadoConCola(
        traslado: traslado,
        nuevoEstado: event.nuevoEstado,
        idUsuario: event.idUsuario,
        ubicacion: event.ubicacion,
        observaciones: event.observaciones,
      );
      final TrasladoEntity actualizado = resultado.traslado;

      emit(EstadoCambiadoSuccess(
        traslado: actualizado,
        estadoAnterior: estadoAnterior,
        pendienteSincronizar: resultado.pendienteSincronizar,
      ));

      if (estadoPrevio is TrasladosLoaded) {
        emit(estadoPrevio.copyWith(
          traslados: estadoPrevio.reemplazar(actualizado),
          trasladoSeleccionado: estadoPrevio.trasladoSeleccionado?.id == actualizado.id ? actualizado : null,
        ));
      } else {
        emit(TrasladosLoaded(traslados: <TrasladoEntity>[actualizado], trasladoSeleccionado: actualizado));
      }
    } catch (e, stackTrace) {
      AppLogger.failOperation('Cambiar estado del traslado', e, stackTrace, tag: _tag);
      emit(CambioEstadoFallido(
        idTraslado: event.idTraslado,
        mensaje: ErrorMapper.mensaje(e, accion: 'cambiar el estado'),
      ));
      // ✅ Se restaura el estado anterior: la lista no desaparece por un fallo
      if (estadoPrevio is TrasladosLoaded) emit(estadoPrevio);
    }
  }

  TrasladoEntity? _buscarEnEstado(String id) {
    final TrasladosState actual = state;
    if (actual is! TrasladosLoaded) return null;
    if (actual.trasladoSeleccionado?.id == id) return actual.trasladoSeleccionado;
    return actual.getTrasladoById(id);
  }

  /// Refresca los traslados manualmente (sin interrumpir la UI si falla)
  Future<void> _onRefrescarTraslados(
    RefrescarTraslados event,
    Emitter<TrasladosState> emit,
  ) async {
    final TrasladosState actual = state;
    if (actual is! TrasladosLoaded) return;
    final String? idConductor = _idConductor ??
        (actual.traslados.isNotEmpty ? actual.traslados.first.idConductor : null);
    if (idConductor == null) return;

    try {
      final List<TrasladoEntity> traslados = await _repository.getActivosByIdConductor(idConductor);
      final TrasladoEntity? seleccionado = actual.trasladoSeleccionado;
      emit(actual.copyWith(
        traslados: traslados,
        trasladoSeleccionado: seleccionado == null
            ? null
            : traslados.firstWhere((TrasladoEntity t) => t.id == seleccionado.id, orElse: () => seleccionado),
      ));
      // Deslizar para actualizar con red: si el tiempo real seguía caído, se reconecta ya
      // (_idConductor solo existe si este BLoC abrió el canal con IniciarStreamEventos)
      if (_idConductor != null && !_connectionManager.currentState.isConnected) {
        _connectionManager.forceReconnect();
      }
    } catch (e, stackTrace) {
      AppLogger.failOperation('Refrescar traslados', e, stackTrace, tag: _tag);
      emit(TrasladosAviso(ErrorMapper.mensaje(e, accion: 'actualizar los servicios')));
      emit(actual);
    }
  }

  @override
  Future<void> close() {
    AppLogger.info('Cerrando BLoC y cancelando streams', tag: _tag);
    _eventosStreamSubscription?.cancel();
    // ❌ NO cerrar los canales Realtime aquí: varios BLoCs comparten el cliente de
    // Supabase y removeAllChannels() afectaría a todos.
    _connectionManager.dispose();
    return super.close();
  }
}
