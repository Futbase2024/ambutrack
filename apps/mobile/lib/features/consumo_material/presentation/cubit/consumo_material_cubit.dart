import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/consumo_material_repository.dart';

/// Estado de "Material usado" de un traslado
class ConsumoMaterialState extends Equatable {
  const ConsumoMaterialState({
    this.cargando = true,
    this.guardando = false,
    this.dotacion = const <StockVehiculoEntity>[],
    this.previo = const <ConsumoMaterialEntity>[],
    this.cantidades = const <String, int>{},
    this.query = '',
    this.pedirReposicion = true,
    this.error,
  });

  final bool cargando;
  final bool guardando;
  final List<StockVehiculoEntity> dotacion;

  /// Lo ya registrado antes en este traslado
  final List<ConsumoMaterialEntity> previo;

  /// Unidades por línea de dotación (id de `stock_vehiculo`)
  final Map<String, int> cantidades;
  final String query;
  final bool pedirReposicion;
  final String? error;

  int get totalLineas => cantidades.length;

  int cantidadDe(String stockVehiculoId) => cantidades[stockVehiculoId] ?? 0;

  List<StockVehiculoEntity> get visibles {
    final String q = query.trim().toUpperCase();
    if (q.isEmpty) {
      return dotacion;
    }
    return dotacion.where((StockVehiculoEntity s) => (s.productoNombre ?? '').toUpperCase().contains(q)).toList();
  }

  ConsumoMaterialState copyWith({
    bool? cargando,
    bool? guardando,
    List<StockVehiculoEntity>? dotacion,
    List<ConsumoMaterialEntity>? previo,
    Map<String, int>? cantidades,
    String? query,
    bool? pedirReposicion,
    String? error,
  }) {
    return ConsumoMaterialState(
      cargando: cargando ?? this.cargando,
      guardando: guardando ?? this.guardando,
      dotacion: dotacion ?? this.dotacion,
      previo: previo ?? this.previo,
      cantidades: cantidades ?? this.cantidades,
      query: query ?? this.query,
      pedirReposicion: pedirReposicion ?? this.pedirReposicion,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[cargando, guardando, dotacion, previo, cantidades, query, pedirReposicion, error];
}

/// Resultado de guardar: el consumo registrado o el error
typedef GuardadoConsumo = ({ResultadoConsumoServicio? resultado, String? error});

/// Material usado en un traslado: se elige de la dotación del vehículo y se descuenta por FEFO
class ConsumoMaterialCubit extends Cubit<ConsumoMaterialState> {
  ConsumoMaterialCubit(this._repository, {required this.trasladoId, required this.vehiculoId})
    : super(const ConsumoMaterialState());

  final ConsumoMaterialRepository _repository;
  final String trasladoId;
  final String vehiculoId;

  Future<void> cargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final (List<StockVehiculoEntity> dotacion, List<ConsumoMaterialEntity> previo) = await (
        _repository.getDotacion(vehiculoId),
        _repository.getConsumo(trasladoId),
      ).wait;
      final List<StockVehiculoEntity> lineas = dotacion.where((StockVehiculoEntity s) => !s.excluido).toList()
        ..sort(
          (StockVehiculoEntity a, StockVehiculoEntity b) => (a.productoNombre ?? '').compareTo(b.productoNombre ?? ''),
        );
      emit(state.copyWith(cargando: false, dotacion: lineas, previo: previo));
    } catch (e) {
      debugPrint('❌ ConsumoMaterialCubit: $e');
      emit(state.copyWith(cargando: false, error: 'No se pudo cargar el material del vehículo'));
    }
  }

  void buscar(String q) => emit(state.copyWith(query: q));

  void alternarReposicion() => emit(state.copyWith(pedirReposicion: !state.pedirReposicion));

  /// Fija las unidades de una línea (0 la quita); máximo 999
  void fijarCantidad(String stockVehiculoId, int cantidad) {
    final Map<String, int> c = Map<String, int>.of(state.cantidades);
    if (cantidad <= 0) {
      c.remove(stockVehiculoId);
    } else {
      c[stockVehiculoId] = cantidad > 999 ? 999 : cantidad;
    }
    emit(state.copyWith(cantidades: c));
  }

  Future<GuardadoConsumo> guardar({String? observaciones}) async {
    if (state.cantidades.isEmpty) {
      return (resultado: null, error: 'Marca al menos un material.');
    }
    emit(state.copyWith(guardando: true));
    try {
      final ResultadoConsumoServicio r = await _repository.registrar(
        trasladoId: trasladoId,
        pedirReposicion: state.pedirReposicion,
        observaciones: observaciones,
        lineas: state.cantidades.entries
            .map((MapEntry<String, int> e) => LineaConsumoServicio(stockVehiculoId: e.key, cantidad: e.value))
            .toList(),
      );
      emit(state.copyWith(guardando: false, cantidades: const <String, int>{}));
      await cargar();
      return (resultado: r, error: null);
    } catch (e) {
      debugPrint('❌ ConsumoMaterialCubit.guardar: $e');
      emit(state.copyWith(guardando: false));
      return (resultado: null, error: e.toString());
    }
  }
}
