part of 'traslados_bloc.dart';

/// Event Ledger: Realtime sin polling (asignaciones, desasignaciones y cambios
/// de estado hechos desde la web)
mixin _TrasladosRealtime on Bloc<TrasladosEvent, TrasladosState> {
  static const String _tagRt = 'TrasladosBloc';

  /// Estados con los que NO se debe aceptar una asignación (el backend
  /// debería haberlo reseteado a "asignado"; "enviado" sí es válido)
  static const Set<EstadoTraslado> _estadosInvalidosAlAsignar = <EstadoTraslado>{
    EstadoTraslado.recibido,
    EstadoTraslado.recibidoConductor,
    EstadoTraslado.enOrigen,
    EstadoTraslado.saliendoOrigen,
    EstadoTraslado.enTransito,
    EstadoTraslado.enDestino,
    EstadoTraslado.finalizado,
    EstadoTraslado.cancelado,
    EstadoTraslado.noRealizado,
  };

  /// Estados a los que coordinación lleva un traslado para retirarlo
  static const Set<EstadoTraslado> _estadosRetirado = <EstadoTraslado>{
    EstadoTraslado.cancelado,
    EstadoTraslado.anulado,
    EstadoTraslado.noRealizado,
    EstadoTraslado.suspendido,
  };

  TrasladosRepository get _repository;
  RealtimeConnectionManager get _connectionManager;

  StreamSubscription<TrasladoEventoEntity>? _eventosStreamSubscription;
  String? _idConductor;

  Future<void> _onIniciarStreamEventos(
    IniciarStreamEventos event,
    Emitter<TrasladosState> emit,
  ) async {
    try {
      _idConductor = event.idConductor;
      await _eventosStreamSubscription?.cancel();

      // En el detalle, CargarTraslado corre a la vez: si ya cargó el traslado
      // seleccionado no se debe pisar (spinner infinito)
      if (state is! TrasladosLoaded) emit(const TrasladosLoading());
      final List<TrasladoEntity> traslados = await _repository.getActivosByIdConductor(event.idConductor);
      final TrasladosState actual = state;
      emit(actual is TrasladosLoaded ? actual.copyWith(traslados: traslados) : TrasladosLoaded(traslados: traslados));

      _registrarReconexion();
      _eventosStreamSubscription = _repository
          .streamEventosConductor(event.idConductor, onEstadoCanal: _onEstadoCanal)
          .listen(
            (TrasladoEventoEntity evento) => add(EventoTrasladoRecibido(evento, event.idConductor)),
            onError: (Object error) => AppLogger.error('Error en stream de eventos', error, null, tag: _tagRt),
            onDone: () => AppLogger.warning('Stream de eventos cerrado', tag: _tagRt),
          );
    } catch (e, stackTrace) {
      AppLogger.failOperation('Iniciar stream de eventos', e, stackTrace, tag: _tagRt);
      final TrasladosState actual = state;
      if (actual is TrasladosLoaded) {
        emit(TrasladosAviso(ErrorMapper.mensaje(e, accion: 'conectar en tiempo real')));
        emit(actual);
      } else {
        emit(TrasladosError(ErrorMapper.mensaje(e, accion: 'cargar los servicios')));
      }
    }
  }

  /// Estado real del canal → ConnectionManager (aviso "Sin conexión")
  ///
  /// Antes solo se informaban los errores: el gestor pasaba a "reconectando" y
  /// nunca volvía a "conectado", así que el aviso se quedaba fijo aunque hubiera red.
  void _onEstadoCanal(bool conectado, Object? error) {
    if (conectado) {
      _connectionManager.onSubscribeStatus(RealtimeSubscribeStatus.subscribed);
    } else if (error != null) {
      _connectionManager.onSubscribeStatus(RealtimeSubscribeStatus.channelError, error);
    } else {
      _connectionManager.onSubscribeStatus(RealtimeSubscribeStatus.closed);
    }
  }

  /// Reintento del ConnectionManager: recrea el canal y relee la lista
  void _registrarReconexion() {
    _connectionManager.onReconnect(() async {
      final String? id = _idConductor;
      if (id != null && !isClosed) add(IniciarStreamEventos(id));
    });
  }

  /// Procesa eventos recibidos desde Realtime y actualiza la lista local
  Future<void> _onEventoTrasladoRecibido(
    EventoTrasladoRecibido event,
    Emitter<TrasladosState> emit,
  ) async {
    if (state is! TrasladosLoaded) return;
    final TrasladoEventoEntity evento = event.evento;
    final String miId = event.idConductor;
    debugPrint('🔔 [TrasladosBloc] ${evento.eventType.label} · ${evento.trasladoId}');

    try {
      switch (evento.eventType) {
        case EventoTrasladoType.assigned:
        case EventoTrasladoType.reassigned:
          if (evento.newConductorId == miId) {
            await _alAsignarme(evento, emit);
          } else if (evento.oldConductorId == miId) {
            _alQuitarme(evento.trasladoId, emit);
          }
        case EventoTrasladoType.unassigned:
          if (evento.oldConductorId == miId) _alQuitarme(evento.trasladoId, emit);
        case EventoTrasladoType.statusChanged:
        case EventoTrasladoType.cancelled:
          await _alCambiarEstado(evento.trasladoId, emit);
        case EventoTrasladoType.started:
        case EventoTrasladoType.completed:
        case EventoTrasladoType.inTransit:
          break;
      }
    } catch (e, stackTrace) {
      // No se emite error para no bloquear el stream
      AppLogger.failOperation('Procesar evento Realtime', e, stackTrace, tag: _tagRt);
    }
  }

  Future<void> _alAsignarme(TrasladoEventoEntity evento, Emitter<TrasladosState> emit) async {
    final TrasladoEntity traslado = await _repository.getById(evento.trasladoId);
    final EstadoTraslado? estado = EstadoTraslado.fromValue(traslado.estado);
    if (estado != null && _estadosInvalidosAlAsignar.contains(estado)) {
      debugPrint('⚠️ [TrasladosBloc] Asignación ignorada: estado inconsistente "${estado.value}"');
      return;
    }

    // Se relee el estado tras el await para no pisar cambios intermedios
    final TrasladosState actual = state;
    if (actual is! TrasladosLoaded) return;
    final bool existe = actual.getTrasladoById(traslado.id) != null;

    emit(TrasladoAsignado(
      traslado: traslado,
      esReasignacion: evento.eventType == EventoTrasladoType.reassigned,
    ));

    final TrasladoEntity? seleccionado = actual.trasladoSeleccionado;
    emit(actual.copyWith(
      traslados: existe ? actual.reemplazar(traslado) : <TrasladoEntity>[...actual.traslados, traslado],
      trasladoSeleccionado: seleccionado == null || seleccionado.id == traslado.id ? traslado : seleccionado,
    ));
  }

  void _alQuitarme(String idTraslado, Emitter<TrasladosState> emit) {
    final TrasladosState actual = state;
    if (actual is! TrasladosLoaded) return;
    final TrasladoEntity? quitado = actual.getTrasladoById(idTraslado);
    if (quitado == null) return;

    emit(TrasladoDesasignado(traslado: quitado));

    final bool eraSeleccionado = actual.trasladoSeleccionado?.id == idTraslado;
    emit(actual.copyWith(
      traslados: actual.traslados.where((TrasladoEntity t) => t.id != idTraslado).toList(),
      clearTrasladoSeleccionado: eraSeleccionado,
      clearPaciente: eraSeleccionado,
    ));
  }

  Future<void> _alCambiarEstado(String idTraslado, Emitter<TrasladosState> emit) async {
    final TrasladosLoaded previo = state as TrasladosLoaded;
    final TrasladoEntity? anterior = previo.trasladoSeleccionado?.id == idTraslado
        ? previo.trasladoSeleccionado
        : previo.getTrasladoById(idTraslado);
    if (anterior == null) return;

    final TrasladoEntity traslado;
    try {
      traslado = await _repository.getById(idTraslado);
    } catch (e) {
      if (!ErrorMapper.esNoEncontrado(e)) rethrow;
      _retirar(idTraslado, anterior, null, emit);
      return;
    }
    if (_fueRetirado(anterior, traslado)) {
      _retirar(idTraslado, traslado, EstadoTraslado.fromValue(traslado.estado), emit);
      return;
    }

    final TrasladosState actual = state;
    if (actual is! TrasladosLoaded) return;
    emit(actual.copyWith(
      traslados: actual.reemplazar(traslado),
      trasladoSeleccionado: actual.trasladoSeleccionado?.id == idTraslado ? traslado : null,
    ));
  }

  /// El conductor lo tenía en curso y coordinación lo ha anulado/cancelado
  bool _fueRetirado(TrasladoEntity? anterior, TrasladoEntity nuevo) {
    final EstadoTraslado? previo = EstadoTraslado.fromValue(anterior?.estado);
    final EstadoTraslado? actual = EstadoTraslado.fromValue(nuevo.estado);
    return (previo?.estaEnCurso ?? false) && _estadosRetirado.contains(actual);
  }

  /// Quita el traslado de la lista; si estaba abierto, avisa para cerrar el detalle
  void _retirar(String idTraslado, TrasladoEntity ultimo, EstadoTraslado? estado, Emitter<TrasladosState> emit) {
    final TrasladosState actual = state;
    if (actual is! TrasladosLoaded) return;
    if (actual.trasladoSeleccionado?.id == idTraslado) {
      emit(TrasladoNoDisponible(idTraslado: idTraslado, traslado: ultimo, estado: estado));
      return;
    }
    emit(actual.copyWith(traslados: actual.traslados.where((TrasladoEntity t) => t.id != idTraslado).toList()));
  }
}
