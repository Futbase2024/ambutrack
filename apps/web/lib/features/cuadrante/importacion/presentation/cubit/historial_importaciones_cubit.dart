import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/repositories/importacion_cuadrante_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Estado del historial de importaciones del cuadrante
class HistorialImportacionesState extends Equatable {
  const HistorialImportacionesState({
    this.cargando = true,
    this.importaciones = const <ImportacionCuadranteEntity>[],
    this.deshaciendoId,
    this.deshecha,
    this.huboCambios = false,
    this.error,
  });

  final bool cargando;

  /// De la más reciente a la más antigua
  final List<ImportacionCuadranteEntity> importaciones;
  final String? deshaciendoId;

  /// Última importación deshecha (para el aviso de éxito)
  final ImportacionCuadranteEntity? deshecha;

  /// Se deshizo algo: hay que refrescar el cuadrante al cerrar
  final bool huboCambios;
  final String? error;

  bool get ocupado => cargando || deshaciendoId != null;

  /// Solo se puede deshacer la última importación aplicada de cada mes
  Set<String> get deshacibles {
    final Set<int> meses = <int>{};
    final Set<String> ids = <String>{};
    for (final ImportacionCuadranteEntity i in importaciones) {
      if (i.aplicada && meses.add(i.anio * 100 + i.mes)) {
        ids.add(i.id);
      }
    }
    return ids;
  }

  HistorialImportacionesState copyWith({
    bool? cargando,
    List<ImportacionCuadranteEntity>? importaciones,
    String? deshaciendoId,
    bool limpiarDeshaciendo = false,
    ImportacionCuadranteEntity? deshecha,
    bool? huboCambios,
    String? error,
  }) {
    return HistorialImportacionesState(
      cargando: cargando ?? this.cargando,
      importaciones: importaciones ?? this.importaciones,
      deshaciendoId: limpiarDeshaciendo ? null : (deshaciendoId ?? this.deshaciendoId),
      // El aviso y el error solo duran una emisión
      deshecha: deshecha,
      huboCambios: huboCambios ?? this.huboCambios,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[cargando, importaciones, deshaciendoId, deshecha, huboCambios, error];
}

/// Lista las importaciones del cuadrante y permite deshacer la última de cada mes
class HistorialImportacionesCubit extends Cubit<HistorialImportacionesState> {
  HistorialImportacionesCubit(this._repository) : super(const HistorialImportacionesState());

  final ImportacionCuadranteRepository _repository;

  Future<void> cargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final List<ImportacionCuadranteEntity> lista = await _repository.getHistorial();
      emit(state.copyWith(cargando: false, importaciones: lista));
    } on Exception catch (e) {
      debugPrint('❌ HistorialImportacionesCubit.cargar: $e');
      emit(state.copyWith(cargando: false, error: e.toString()));
    }
  }

  Future<void> deshacer(ImportacionCuadranteEntity importacion) async {
    if (state.ocupado || !state.deshacibles.contains(importacion.id)) {
      return;
    }
    emit(state.copyWith(deshaciendoId: importacion.id));
    try {
      await _repository.deshacer(importacion.id);
      // Ya está deshecha aunque falle la recarga de la lista
      emit(state.copyWith(huboCambios: true));
      final List<ImportacionCuadranteEntity> lista = await _repository.getHistorial();
      emit(state.copyWith(importaciones: lista, limpiarDeshaciendo: true, deshecha: importacion, huboCambios: true));
    } on Exception catch (e) {
      debugPrint('❌ HistorialImportacionesCubit.deshacer: $e');
      emit(state.copyWith(limpiarDeshaciendo: true, error: e.toString()));
    }
  }
}
