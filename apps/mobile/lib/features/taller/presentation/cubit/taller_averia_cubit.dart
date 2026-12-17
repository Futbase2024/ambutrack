import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/taller_repository.dart';

class TallerAveriaState extends Equatable {
  const TallerAveriaState({
    this.cargando = true,
    this.ordenes = const <OrdenReparacionEntity>[],
    this.mecanicos = const <MecanicoTallerEntity>[],
  });

  final bool cargando;

  /// Órdenes de reparación abiertas a partir de esta avería (más reciente primero)
  final List<OrdenReparacionEntity> ordenes;

  /// Mecánicos y jefes de mantenimiento de la empresa (para mostrar el nombre del asignado)
  final List<MecanicoTallerEntity> mecanicos;

  /// Nombre de la persona con id [id], o null si no está en la lista
  String? nombreDe(String? id) => mecanicos.where((MecanicoTallerEntity m) => m.id == id).firstOrNull?.nombre;

  /// true si alguna orden sigue viva (ni cerrada ni anulada)
  bool get tieneOrdenViva => ordenes.any(
    (OrdenReparacionEntity o) => o.estado != EstadoOrdenReparacion.cerrada && o.estado != EstadoOrdenReparacion.anulada,
  );

  @override
  List<Object?> get props => <Object?>[cargando, ordenes, mecanicos];
}

/// Parte de taller de una avería: sus órdenes de reparación y los mecánicos disponibles
class TallerAveriaCubit extends Cubit<TallerAveriaState> {
  TallerAveriaCubit(this._repo) : super(const TallerAveriaState());

  final TallerRepository _repo;

  Future<void> cargar(IncidenciaVehiculoEntity averia) async {
    List<OrdenReparacionEntity> ordenes = state.ordenes;
    List<MecanicoTallerEntity> mecanicos = state.mecanicos;
    try {
      ordenes = (await _repo.getOrdenesDeVehiculo(
        averia.vehiculoId,
      )).where((OrdenReparacionEntity o) => o.incidenciaId == averia.id).toList();
    } catch (e) {
      debugPrint('❌ [TallerAveriaCubit] Error al cargar órdenes: $e');
    }
    try {
      mecanicos = await _repo.getMecanicos();
    } catch (e) {
      debugPrint('⚠️ [TallerAveriaCubit] Mecánicos no disponibles: $e');
    }
    if (!isClosed) {
      emit(TallerAveriaState(cargando: false, ordenes: ordenes, mecanicos: mecanicos));
    }
  }

  Future<List<MecanicoTallerEntity>> mecanicos() async =>
      state.mecanicos.isNotEmpty ? state.mecanicos : _repo.getMecanicos();
}
