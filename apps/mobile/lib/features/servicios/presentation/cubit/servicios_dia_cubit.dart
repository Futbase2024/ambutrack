import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/traslados_repository.dart';

/// Día elegido en "Mis servicios" y sus traslados ya cerrados
///
/// Los activos llegan en tiempo real por el TrasladosBloc; aquí solo se piden
/// por fecha los cerrados (finalizados, no realizados…) del día elegido.
class ServiciosDiaState extends Equatable {
  const ServiciosDiaState({
    required this.dia,
    required this.hoy,
    this.cerrados = const <TrasladoEntity>[],
    this.cargando = false,
    this.error = false,
  });

  final DateTime dia;
  final DateTime hoy;
  final List<TrasladoEntity> cerrados;
  final bool cargando;
  final bool error;

  bool get esHoy => dia == hoy;

  ServiciosDiaState copyWith({DateTime? dia, List<TrasladoEntity>? cerrados, bool? cargando, bool? error}) {
    return ServiciosDiaState(
      dia: dia ?? this.dia,
      hoy: hoy,
      cerrados: cerrados ?? this.cerrados,
      cargando: cargando ?? this.cargando,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => <Object?>[dia, hoy, cerrados, cargando, error];
}

class ServiciosDiaCubit extends Cubit<ServiciosDiaState> {
  ServiciosDiaCubit({
    required TrasladosRepository repository,
    required String idConductor,
    DateTime Function()? reloj,
  })  : _repository = repository,
        _idConductor = idConductor,
        super(_inicial((reloj ?? DateTime.now)()));

  final TrasladosRepository _repository;
  final String _idConductor;

  static ServiciosDiaState _inicial(DateTime ahora) {
    final DateTime hoy = soloFecha(ahora);
    return ServiciosDiaState(dia: hoy, hoy: hoy);
  }

  static DateTime soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Días de la tira: semana natural de hoy, de lunes a domingo
  List<DateTime> get diasVisibles {
    final int lunes = state.hoy.day - (state.hoy.weekday - DateTime.monday);
    return <DateTime>[for (int i = 0; i < 7; i++) DateTime(state.hoy.year, state.hoy.month, lunes + i)];
  }

  Future<void> seleccionar(DateTime dia) async {
    final DateTime fecha = soloFecha(dia);
    if (fecha == state.dia && !state.error) return;
    emit(state.copyWith(dia: fecha, cerrados: const <TrasladoEntity>[]));
    await recargar();
  }

  /// Pide los cerrados del día elegido (los días futuros no tienen)
  Future<void> recargar() async {
    final DateTime dia = state.dia;
    if (dia.isAfter(state.hoy)) {
      emit(state.copyWith(cerrados: const <TrasladoEntity>[], cargando: false, error: false));
      return;
    }
    emit(state.copyWith(cargando: true, error: false));
    try {
      final List<TrasladoEntity> todos =
          await _repository.getByRangoFechas(fechaInicio: dia, fechaFin: dia, idConductor: _idConductor);
      // Si mientras tanto se eligió otro día, se descarta la respuesta
      if (isClosed || state.dia != dia) return;
      final List<TrasladoEntity> cerrados = todos
          .where((TrasladoEntity t) => !(EstadoTraslado.fromValue(t.estado)?.estaEnCurso ?? false))
          .toList();
      emit(state.copyWith(cerrados: cerrados, cargando: false));
    } catch (e) {
      debugPrint('❌ [ServiciosDiaCubit] Error cargando servicios del $dia: $e');
      if (!isClosed && state.dia == dia) {
        emit(state.copyWith(cargando: false, error: true));
      }
    }
  }
}
