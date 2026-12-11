import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/encuesta_satisfaccion_repository.dart';

/// ¿El traslado ya tiene encuesta? (tarjeta del detalle)
class EncuestaTrasladoState extends Equatable {
  const EncuestaTrasladoState({this.cargando = true, this.encuesta, this.error = false});

  final bool cargando;
  final EncuestaSatisfaccionEntity? encuesta;

  /// No se pudo consultar (p. ej. sin cobertura)
  final bool error;

  bool get registrada => encuesta != null;

  @override
  List<Object?> get props => <Object?>[cargando, encuesta, error];
}

/// Consulta la encuesta registrada de un traslado
class EncuestaTrasladoCubit extends Cubit<EncuestaTrasladoState> {
  EncuestaTrasladoCubit(this._repository, {required this.trasladoId}) : super(const EncuestaTrasladoState());

  final EncuestaSatisfaccionRepository _repository;
  final String trasladoId;

  Future<void> cargar() async {
    emit(EncuestaTrasladoState(encuesta: state.encuesta));
    try {
      final EncuestaSatisfaccionEntity? e = await _repository.getByTraslado(trasladoId);
      emit(EncuestaTrasladoState(cargando: false, encuesta: e));
    } catch (e) {
      debugPrint('❌ EncuestaTrasladoCubit: $e');
      emit(EncuestaTrasladoState(cargando: false, encuesta: state.encuesta, error: true));
    }
  }
}
