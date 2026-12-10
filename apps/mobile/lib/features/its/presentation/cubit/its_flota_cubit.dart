import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/its_repository.dart';
import '../utils/its_formato.dart';

class ItsFlotaState extends Equatable {
  const ItsFlotaState({
    this.carga = CargaJefatura.cargando,
    this.estados = const <ItsEstadoVehiculoEntity>[],
    this.filtro = FiltroIts.todos,
    this.busqueda = '',
    this.error,
  });

  final CargaJefatura carga;

  /// Estado de la ITS de cada vehículo, los más urgentes primero
  final List<ItsEstadoVehiculoEntity> estados;
  final FiltroIts filtro;
  final String busqueda;
  final String? error;

  List<ItsEstadoVehiculoEntity> get visibles {
    final String q = busqueda.trim().toLowerCase();
    return estados
        .where((ItsEstadoVehiculoEntity e) => filtro.admite(e.estado))
        .where((ItsEstadoVehiculoEntity e) => q.isEmpty || etiquetaEstadoIts(e).toLowerCase().contains(q))
        .toList();
  }

  /// Vehículos que vencen pronto, caducados o desfavorables
  List<ItsEstadoVehiculoEntity> get requierenAtencion =>
      estados.where((ItsEstadoVehiculoEntity e) => itsRequiereAtencion(e.estado)).toList();

  int contar(FiltroIts f) => estados.where((ItsEstadoVehiculoEntity e) => f.admite(e.estado)).length;

  ItsFlotaState copyWith({
    CargaJefatura? carga,
    List<ItsEstadoVehiculoEntity>? estados,
    FiltroIts? filtro,
    String? busqueda,
    String? error,
  }) {
    return ItsFlotaState(
      carga: carga ?? this.carga,
      estados: estados ?? this.estados,
      filtro: filtro ?? this.filtro,
      busqueda: busqueda ?? this.busqueda,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, estados, filtro, busqueda, error];
}

/// Estado de la ITS de toda la flota (lista con filtros y tarjeta de Inicio)
class ItsFlotaCubit extends Cubit<ItsFlotaState> {
  ItsFlotaCubit(this._repository) : super(const ItsFlotaState());

  final ItsRepository _repository;

  Future<void> cargar() async {
    try {
      final List<ItsEstadoVehiculoEntity> estados = await _repository.getEstadoFlota();
      emit(state.copyWith(carga: CargaJefatura.listo, estados: estados));
    } catch (e) {
      debugPrint('❌ [ItsFlotaCubit] Error al cargar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se ha podido cargar el estado de las ITS.'));
    }
  }

  void filtrar(FiltroIts filtro) => emit(state.copyWith(filtro: filtro));

  void buscar(String texto) => emit(state.copyWith(busqueda: texto));
}
