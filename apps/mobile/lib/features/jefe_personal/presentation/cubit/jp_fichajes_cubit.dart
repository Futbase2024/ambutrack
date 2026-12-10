import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jefatura_personal_repository.dart';
import 'jp_carga_state.dart';

/// Jornadas sin cerrar e inicios fuera de base pendientes
class JpFichajesCubit extends Cubit<JpCargaState<List<FichajeJefaturaEntity>>> {
  JpFichajesCubit(this._repository) : super(const JpCargaState<List<FichajeJefaturaEntity>>());

  final JefaturaPersonalRepository _repository;

  Future<void> cargar() async {
    emit(state.recargando());
    try {
      emit(state.conDatos(await _repository.getFichajes()));
    } catch (e) {
      debugPrint('❌ JpFichajesCubit: $e');
      emit(state.conError(jpMensajeError(e)));
    }
  }

  /// Devuelve null si va bien o el mensaje de error
  Future<String?> resolver(
    FichajeJefaturaEntity f,
    AccionFichajeJefatura accion, {
    String? motivo,
    DateTime? horaSalida,
  }) async {
    try {
      await _repository.resolverFichaje(inicioId: f.id, accion: accion, motivo: motivo, horaSalida: horaSalida);
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ JpFichajesCubit.resolver: $e');
      return jpMensajeError(e);
    }
  }
}
