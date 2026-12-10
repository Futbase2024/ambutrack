import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jefatura_personal_repository.dart';
import 'jp_carga_state.dart';

/// Fichajes por revisar y correcciones recientes (constancia de auditoría)
class JpFichajesDatos extends Equatable {
  const JpFichajesDatos({required this.pendientes, required this.correcciones});

  final List<FichajeJefaturaEntity> pendientes;
  final List<CorreccionFichajeEntity> correcciones;

  bool get vacio => pendientes.isEmpty && correcciones.isEmpty;

  @override
  List<Object?> get props => <Object?>[pendientes, correcciones];
}

/// Jornadas sin cerrar, inicios fuera de base pendientes y correcciones de los últimos 7 días
class JpFichajesCubit extends Cubit<JpCargaState<JpFichajesDatos>> {
  JpFichajesCubit(this._repository) : super(const JpCargaState<JpFichajesDatos>());

  final JefaturaPersonalRepository _repository;

  Future<void> cargar() async {
    emit(state.recargando());
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _repository.getFichajes(),
        _repository.getCorreccionesFichaje(),
      ]);
      emit(
        state.conDatos(
          JpFichajesDatos(
            pendientes: r[0] as List<FichajeJefaturaEntity>,
            correcciones: r[1] as List<CorreccionFichajeEntity>,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ JpFichajesCubit: $e');
      emit(state.conError(jpMensajeError(e)));
    }
  }

  /// Valida o rechaza un inicio fuera de base. Devuelve null si va bien o el mensaje de error.
  Future<String?> resolver(FichajeJefaturaEntity f, AccionFichajeJefatura accion, {String? motivo}) =>
      _ejecutar(() => _repository.resolverFichaje(inicioId: f.id, accion: accion, motivo: motivo));

  /// Corrige entrada y salida de una jornada. Devuelve null si va bien o el mensaje de error.
  Future<String?> corregir(
    FichajeJefaturaEntity f, {
    required DateTime entrada,
    required DateTime salida,
    required String motivo,
  }) => _ejecutar(() => _repository.corregirFichaje(inicioId: f.id, entrada: entrada, salida: salida, motivo: motivo));

  Future<String?> _ejecutar(Future<void> Function() accion) async {
    try {
      await accion();
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ JpFichajesCubit: $e');
      return jpMensajeError(e);
    }
  }
}
