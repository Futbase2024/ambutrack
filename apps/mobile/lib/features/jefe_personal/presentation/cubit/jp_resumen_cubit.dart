import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jefatura_personal_repository.dart';
import 'jp_carga_state.dart';

/// Resumen de Inicio del jefe de personal
class JpResumenCubit extends Cubit<JpCargaState<ResumenJefePersonalEntity>> {
  JpResumenCubit(this._repository) : super(const JpCargaState<ResumenJefePersonalEntity>());

  final JefaturaPersonalRepository _repository;

  Future<void> cargar() async {
    emit(state.recargando());
    try {
      emit(state.conDatos(await _repository.getResumen()));
    } catch (e) {
      debugPrint('❌ JpResumenCubit: $e');
      emit(state.conError(jpMensajeError(e)));
    }
  }
}
