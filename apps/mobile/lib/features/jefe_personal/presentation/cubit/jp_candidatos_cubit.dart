import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jefatura_personal_repository.dart';
import 'jp_carga_state.dart';

/// Personal disponible para cubrir un hueco, ordenado por idoneidad
class JpCandidatosCubit extends Cubit<JpCargaState<List<CandidatoHuecoEntity>>> {
  JpCandidatosCubit(this._repository) : super(const JpCargaState<List<CandidatoHuecoEntity>>());

  final JefaturaPersonalRepository _repository;

  Future<void> cargar({required DateTime fecha, required FranjaTurno franja, String? dotacionId}) async {
    emit(state.recargando());
    try {
      emit(state.conDatos(await _repository.getCandidatosHueco(fecha: fecha, franja: franja, dotacionId: dotacionId)));
    } catch (e) {
      debugPrint('❌ JpCandidatosCubit: $e');
      emit(state.conError(jpMensajeError(e)));
    }
  }
}
