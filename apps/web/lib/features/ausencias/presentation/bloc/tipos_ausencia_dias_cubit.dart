import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/tipo_ausencia_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Resultado de la última escritura
enum TiposDiasOperacion { ninguna, guardando, guardada, error }

/// Estado del diálogo de días por convenio de los tipos de ausencia
class TiposAusenciaDiasState extends Equatable {
  const TiposAusenciaDiasState({
    this.cargando = true,
    this.tipos = const <TipoAusenciaEntity>[],
    this.operacion = TiposDiasOperacion.ninguna,
    this.error,
  });

  final bool cargando;
  final List<TipoAusenciaEntity> tipos;
  final TiposDiasOperacion operacion;
  final String? error;

  TiposAusenciaDiasState copyWith({
    bool? cargando,
    List<TipoAusenciaEntity>? tipos,
    TiposDiasOperacion? operacion,
    String? error,
  }) {
    return TiposAusenciaDiasState(
      cargando: cargando ?? this.cargando,
      tipos: tipos ?? this.tipos,
      operacion: operacion ?? this.operacion,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[cargando, tipos, operacion, error];
}

/// Carga los tipos de ausencia y guarda sus días anuales por defecto
class TiposAusenciaDiasCubit extends Cubit<TiposAusenciaDiasState> {
  TiposAusenciaDiasCubit(this._repository) : super(const TiposAusenciaDiasState());

  final TipoAusenciaRepository _repository;

  Future<void> cargar() async {
    try {
      final List<TipoAusenciaEntity> tipos = await _repository.getAll();
      emit(TiposAusenciaDiasState(cargando: false, tipos: tipos));
    } catch (e) {
      debugPrint('❌ TiposAusenciaDiasCubit: error al cargar: $e');
      emit(state.copyWith(cargando: false, error: 'No se pudieron cargar los tipos de ausencia: $e'));
    }
  }

  /// [dias] null = sin límite. [computo]: cómo se cuentan los días del motivo
  Future<void> guardarDias(TipoAusenciaEntity tipo, int? dias, ComputoDias computo) async {
    emit(state.copyWith(operacion: TiposDiasOperacion.guardando));
    try {
      final TipoAusenciaEntity guardado = await _repository.update(
        tipo.copyWith(diasAnuales: dias, limpiarDiasAnuales: dias == null, computoDias: computo),
      );
      final List<TipoAusenciaEntity> tipos = <TipoAusenciaEntity>[
        for (final TipoAusenciaEntity t in state.tipos)
          if (t.id == guardado.id) guardado else t,
      ];
      emit(state.copyWith(tipos: tipos, operacion: TiposDiasOperacion.guardada));
    } catch (e) {
      debugPrint('❌ TiposAusenciaDiasCubit: error al guardar: $e');
      emit(state.copyWith(operacion: TiposDiasOperacion.error, error: '$e'));
    }
  }
}
