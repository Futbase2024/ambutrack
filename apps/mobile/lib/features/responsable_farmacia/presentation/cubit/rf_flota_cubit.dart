import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../its/domain/repositories/its_repository.dart';
import '../../domain/repositories/rf_flota_repository.dart';

class RfFlotaState extends Equatable {
  const RfFlotaState({
    this.carga = CargaJefatura.cargando,
    this.vehiculos = const <VehiculoEntity>[],
    this.its = const <String, ItsEstadoVehiculoEntity>{},
    this.busqueda = '',
    this.error,
  });

  final CargaJefatura carga;
  final List<VehiculoEntity> vehiculos;

  /// Estado de la ITS por ID de vehículo
  final Map<String, ItsEstadoVehiculoEntity> its;
  final String busqueda;
  final String? error;

  List<VehiculoEntity> get visibles {
    final String q = busqueda.trim().toLowerCase();
    if (q.isEmpty) {
      return vehiculos;
    }
    return vehiculos
        .where((VehiculoEntity v) => '${etiquetaVehiculo(v)} ${v.tipoVehiculo}'.toLowerCase().contains(q))
        .toList();
  }

  RfFlotaState copyWith({
    CargaJefatura? carga,
    List<VehiculoEntity>? vehiculos,
    Map<String, ItsEstadoVehiculoEntity>? its,
    String? busqueda,
    String? error,
  }) {
    return RfFlotaState(
      carga: carga ?? this.carga,
      vehiculos: vehiculos ?? this.vehiculos,
      its: its ?? this.its,
      busqueda: busqueda ?? this.busqueda,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, vehiculos, its, busqueda, error];
}

/// Flota para el responsable de farmacia: vehículos con su estado de ITS
class RfFlotaCubit extends Cubit<RfFlotaState> {
  RfFlotaCubit(this._flota, this._its) : super(const RfFlotaState());

  final RfFlotaRepository _flota;
  final ItsRepository _its;

  Future<void> cargar() async {
    try {
      final List<VehiculoEntity> vehiculos = ordenarFlota(await _flota.getVehiculos());
      emit(state.copyWith(carga: CargaJefatura.listo, vehiculos: vehiculos));
      await _cargarIts();
    } catch (e) {
      debugPrint('❌ [RfFlotaCubit] Error al cargar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se ha podido cargar la flota.'));
    }
  }

  /// La ITS es informativa en la lista: si falla, la flota sigue siendo usable
  Future<void> _cargarIts() async {
    try {
      final List<ItsEstadoVehiculoEntity> estados = await _its.getEstadoFlota();
      emit(
        state.copyWith(
          its: <String, ItsEstadoVehiculoEntity>{for (final ItsEstadoVehiculoEntity e in estados) e.vehiculoId: e},
        ),
      );
    } catch (e) {
      debugPrint('⚠️ [RfFlotaCubit] Sin estado de ITS: $e');
    }
  }

  void buscar(String texto) => emit(state.copyWith(busqueda: texto));
}
