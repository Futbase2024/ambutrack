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
    this.base,
  });

  final JpCargaState<List<PersonalEstadoEntity>> carga;
  final String busqueda;

  /// null = todos
  final EstadoPersonalHoy? filtro;

  /// null = todas las bases
  final String? base;

  List<PersonalEstadoEntity> get _todos => carga.datos ?? const <PersonalEstadoEntity>[];

  /// Trabajadores que cumplen búsqueda (nombre, categoría, base) y filtros de estado y base
  List<PersonalEstadoEntity> get visibles {
    final String q = busqueda.trim().toLowerCase();
    return _todos.where((PersonalEstadoEntity p) {
      final bool coincide =
          q.isEmpty ||
          p.nombreCompleto.toLowerCase().contains(q) ||
          (p.categoria?.toLowerCase().contains(q) ?? false) ||
          (p.base?.toLowerCase().contains(q) ?? false);
      return coincide && (filtro == null || p.estado == filtro) && (base == null || p.base == base);
    }).toList();
  }

  /// Bases presentes en la plantilla, ordenadas
  List<String> get bases => _todos.map((PersonalEstadoEntity p) => p.base).whereType<String>().toSet().toList()..sort();

  JpPlantillaState copyWith({
    JpCargaState<List<PersonalEstadoEntity>>? carga,
    String? busqueda,
    EstadoPersonalHoy? Function()? filtro,
    String? Function()? base,
  }) {
    return JpPlantillaState(
      carga: carga ?? this.carga,
      busqueda: busqueda ?? this.busqueda,
      filtro: filtro != null ? filtro() : this.filtro,
      base: base != null ? base() : this.base,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, busqueda, filtro, base];
}

/// Plantilla con el estado de hoy de cada trabajador
class JpPlantillaCubit extends Cubit<JpPlantillaState> {
  JpPlantillaCubit(this._repository) : super(const JpPlantillaState());

  final JefaturaPersonalRepository _repository;

  Future<void> cargar() async {
    emit(state.copyWith(carga: state.carga.recargando()));
    try {
      final List<PersonalEstadoEntity> lista = await _repository.getPlantilla();
      emit(state.copyWith(carga: state.carga.conDatos(lista)));
    } catch (e) {
      debugPrint('❌ JpPlantillaCubit: $e');
      emit(state.copyWith(carga: state.carga.conError(jpMensajeError(e))));
    }
  }

  void buscar(String texto) => emit(state.copyWith(busqueda: texto));

  /// Pulsar el filtro activo lo quita
  void filtrar(EstadoPersonalHoy e) => emit(state.copyWith(filtro: () => state.filtro == e ? null : e));

  /// Quita el filtro de estado y el de base ("Todos")
  void quitarFiltro() => emit(state.copyWith(filtro: () => null, base: () => null));

  /// null = todas las bases
  void filtrarBase(String? base) => emit(state.copyWith(base: () => base));
}
