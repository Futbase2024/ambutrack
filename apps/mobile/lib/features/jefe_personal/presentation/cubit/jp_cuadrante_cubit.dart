import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jefatura_personal_repository.dart';
import 'jp_carga_state.dart';

/// Estado del cuadrante: día elegido y sus franjas
class JpCuadranteState extends Equatable {
  const JpCuadranteState({required this.fecha, this.carga = const JpCargaState<List<CoberturaFranjaEntity>>()});

  final DateTime fecha;
  final JpCargaState<List<CoberturaFranjaEntity>> carga;

  @override
  List<Object?> get props => <Object?>[fecha, carga];
}

/// Turnos de un día por franja y huecos frente a las dotaciones
class JpCuadranteCubit extends Cubit<JpCuadranteState> {
  JpCuadranteCubit(this._repository) : super(JpCuadranteState(fecha: _hoy()));

  final JefaturaPersonalRepository _repository;

  Future<void> cargar([DateTime? fecha]) async {
    final DateTime f = fecha ?? state.fecha;
    emit(JpCuadranteState(fecha: f, carga: state.carga.recargando()));
    try {
      final List<CoberturaFranjaEntity> franjas = await _repository.getCuadrante(f);
      if (f == state.fecha) {
        emit(JpCuadranteState(fecha: f, carga: state.carga.conDatos(franjas)));
      }
    } catch (e) {
      debugPrint('❌ JpCuadranteCubit: $e');
      emit(JpCuadranteState(fecha: f, carga: state.carga.conError(jpMensajeError(e))));
    }
  }

  // Por calendario (no por horas): evita saltos con el cambio de hora
  Future<void> moverDias(int dias) =>
      cargar(DateTime(state.fecha.year, state.fecha.month, state.fecha.day + dias));
}

/// Fecha de hoy sin hora
DateTime _hoy() {
  final DateTime n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}
