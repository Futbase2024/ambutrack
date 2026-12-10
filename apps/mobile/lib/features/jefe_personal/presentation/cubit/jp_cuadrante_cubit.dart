import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jefatura_personal_repository.dart';
import 'jp_carga_state.dart';

/// Vista del cuadrante
enum JpVistaCuadrante { dia, semana }

/// Estado del cuadrante: día elegido, vista y datos de día y semana
class JpCuadranteState extends Equatable {
  const JpCuadranteState({
    required this.fecha,
    this.vista = JpVistaCuadrante.dia,
    this.carga = const JpCargaState<List<CoberturaFranjaEntity>>(),
    this.semana = const JpCargaState<List<CoberturaDiaEntity>>(),
  });

  final DateTime fecha;
  final JpVistaCuadrante vista;
  final JpCargaState<List<CoberturaFranjaEntity>> carga;

  /// 7 días desde el lunes de la semana de [fecha]
  final JpCargaState<List<CoberturaDiaEntity>> semana;

  DateTime get lunes => DateTime(fecha.year, fecha.month, fecha.day - (fecha.weekday - 1));

  JpCuadranteState copyWith({
    DateTime? fecha,
    JpVistaCuadrante? vista,
    JpCargaState<List<CoberturaFranjaEntity>>? carga,
    JpCargaState<List<CoberturaDiaEntity>>? semana,
  }) {
    return JpCuadranteState(
      fecha: fecha ?? this.fecha,
      vista: vista ?? this.vista,
      carga: carga ?? this.carga,
      semana: semana ?? this.semana,
    );
  }

  @override
  List<Object?> get props => <Object?>[fecha, vista, carga, semana];
}

/// Turnos de un día por franja, huecos frente a las dotaciones y resumen semanal
class JpCuadranteCubit extends Cubit<JpCuadranteState> {
  JpCuadranteCubit(this._repository) : super(JpCuadranteState(fecha: _hoy()));

  final JefaturaPersonalRepository _repository;

  /// Carga el día [fecha] (y la semana si esa es la vista activa)
  Future<void> cargar([DateTime? fecha]) async {
    final DateTime f = fecha ?? state.fecha;
    final bool otraSemana = !_mismaSemana(f, state.fecha);
    emit(
      state.copyWith(
        fecha: f,
        carga: state.carga.recargando(),
        semana: otraSemana ? const JpCargaState<List<CoberturaDiaEntity>>() : null,
      ),
    );
    if (state.vista == JpVistaCuadrante.semana) {
      await _cargarSemana();
      return;
    }
    try {
      final List<CoberturaFranjaEntity> franjas = await _repository.getCuadrante(f);
      if (f == state.fecha) {
        emit(state.copyWith(carga: state.carga.conDatos(franjas)));
      }
    } catch (e) {
      debugPrint('❌ JpCuadranteCubit: $e');
      emit(state.copyWith(carga: state.carga.conError(jpMensajeError(e))));
    }
  }

  Future<void> cambiarVista(JpVistaCuadrante vista) async {
    if (vista == state.vista) {
      return;
    }
    emit(state.copyWith(vista: vista));
    await cargar();
  }

  /// Desde la vista semanal: abre el día en la vista diaria
  Future<void> abrirDia(DateTime dia) async {
    emit(state.copyWith(vista: JpVistaCuadrante.dia));
    await cargar(dia);
  }

  /// Asigna el hueco y recarga. Devuelve null si va bien o el mensaje de error.
  Future<String?> asignar({required FranjaTurno franja, required String personalId, String? dotacionId}) async {
    try {
      await _repository.asignarHueco(
        fecha: state.fecha,
        franja: franja,
        personalId: personalId,
        dotacionId: dotacionId,
      );
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ JpCuadranteCubit.asignar: $e');
      return jpMensajeError(e);
    }
  }

  Future<void> _cargarSemana() async {
    final DateTime lunes = state.lunes;
    emit(state.copyWith(semana: state.semana.recargando()));
    try {
      final List<CoberturaDiaEntity> dias = await _repository.getCuadranteSemana(lunes);
      if (lunes == state.lunes) {
        emit(state.copyWith(semana: state.semana.conDatos(dias)));
      }
    } catch (e) {
      debugPrint('❌ JpCuadranteCubit.semana: $e');
      emit(state.copyWith(semana: state.semana.conError(jpMensajeError(e))));
    }
  }

  static bool _mismaSemana(DateTime a, DateTime b) {
    DateTime lunes(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));
    return lunes(a) == lunes(b);
  }
}

/// Fecha de hoy sin hora
DateTime _hoy() {
  final DateTime n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}
