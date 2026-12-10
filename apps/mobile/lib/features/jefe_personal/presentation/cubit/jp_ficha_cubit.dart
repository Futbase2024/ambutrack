import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jefatura_personal_repository.dart';
import 'jp_carga_state.dart';

/// Datos de la ficha: fichajes/documentos y saldos del año
class JpFichaDatos extends Equatable {
  const JpFichaDatos({required this.ficha, required this.saldos});

  final FichaPersonalJefaturaEntity ficha;
  final List<SaldoAusenciaEntity> saldos;

  @override
  List<Object?> get props => <Object?>[ficha, saldos];
}

/// Ficha de un trabajador vista por el jefe de personal
class JpFichaCubit extends Cubit<JpCargaState<JpFichaDatos>> {
  JpFichaCubit(this._repository) : super(const JpCargaState<JpFichaDatos>());

  final JefaturaPersonalRepository _repository;

  Future<void> cargar(String personalId) async {
    emit(state.recargando());
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _repository.getFichaPersonal(personalId),
        _repository.getSaldos(personalId),
      ]);
      emit(
        state.conDatos(
          JpFichaDatos(ficha: r[0] as FichaPersonalJefaturaEntity, saldos: r[1] as List<SaldoAusenciaEntity>),
        ),
      );
    } catch (e) {
      debugPrint('❌ JpFichaCubit: $e');
      emit(state.conError(jpMensajeError(e)));
    }
  }
}
