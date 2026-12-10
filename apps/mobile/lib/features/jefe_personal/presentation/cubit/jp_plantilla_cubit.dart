import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jefatura_personal_repository.dart';
import 'jp_carga_state.dart';

/// Estado de la plantilla: lista completa + filtros
class JpPlantillaState extends Equatable {
  const JpPlantillaState({
    this.carga = const JpCargaState<List<PersonalEstadoEntity>>(),
    this.busqueda = '',
    this.filtro,
  });

  final JpCargaState<List<PersonalEstadoEntity>> carga;
  final String busqueda;

  /// null = todos
  final EstadoPersonalHoy? filtro;

  /// Trabajadores que cumplen búsqueda (nombre, categoría) y filtro de estado
  List<PersonalEstadoEntity> get visibles {
    final String q = busqueda.trim().toLowerCase();
    return (carga.datos ?? const <PersonalEstadoEntity>[]).where((PersonalEstadoEntity p) {
      final bool coincide = q.isEmpty ||
          p.nombreCompleto.toLowerCase().contains(q) ||
          (p.categoria?.toLowerCase().contains(q) ?? false);
      return coincide && (filtro == null || p.estado == filtro);
    }).toList();
  }

  int contar(EstadoPersonalHoy e) =>
      (carga.datos ?? const <PersonalEstadoEntity>[]).where((PersonalEstadoEntity p) => p.estado == e).length;

  @override
  List<Object?> get props => <Object?>[carga, busqueda, filtro];
}

/// Plantilla con el estado de hoy de cada trabajador
class JpPlantillaCubit extends Cubit<JpPlantillaState> {
  JpPlantillaCubit(this._repository) : super(const JpPlantillaState());

  final JefaturaPersonalRepository _repository;

  Future<void> cargar() async {
    emit(JpPlantillaState(carga: state.carga.recargando(), busqueda: state.busqueda, filtro: state.filtro));
    try {
      final List<PersonalEstadoEntity> lista = await _repository.getPlantilla();
      emit(JpPlantillaState(carga: state.carga.conDatos(lista), busqueda: state.busqueda, filtro: state.filtro));
    } catch (e) {
      debugPrint('❌ JpPlantillaCubit: $e');
      emit(JpPlantillaState(
        carga: state.carga.conError(jpMensajeError(e)),
        busqueda: state.busqueda,
        filtro: state.filtro,
      ));
    }
  }

  void buscar(String texto) => emit(JpPlantillaState(carga: state.carga, busqueda: texto, filtro: state.filtro));

  /// Pulsar el filtro activo lo quita
  void filtrar(EstadoPersonalHoy e) => emit(JpPlantillaState(
        carga: state.carga,
        busqueda: state.busqueda,
        filtro: state.filtro == e ? null : e,
      ));
}
