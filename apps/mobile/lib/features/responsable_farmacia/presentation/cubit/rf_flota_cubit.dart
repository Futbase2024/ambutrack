import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../its/domain/repositories/its_repository.dart';
import '../../domain/repositories/rf_flota_repository.dart';
import '../utils/rf_estado_vehiculo.dart';

/// Filtros de la flota
enum RfFiltroFlota {
  todos('Todos'),
  conFaltas('Con faltas'),
  oxigenoBajo('Oxígeno bajo'),
  itsProxima('ITS próxima');

  const RfFiltroFlota(this.etiqueta);

  final String etiqueta;
}

class RfFlotaState extends Equatable {
  const RfFlotaState({
    this.carga = CargaJefatura.cargando,
    this.vehiculos = const <VehiculoEntity>[],
    this.resumen = const <String, VehiculoStockResumenEntity>{},
    this.botellas = const <String, List<BotellaOxigenoEntity>>{},
    this.its = const <String, ItsEstadoVehiculoEntity>{},
    this.filtro = RfFiltroFlota.todos,
    this.error,
  });

  final CargaJefatura carga;
  final List<VehiculoEntity> vehiculos;

  /// Resumen de la dotación, botellas y estado de la ITS por ID de vehículo
  final Map<String, VehiculoStockResumenEntity> resumen;
  final Map<String, List<BotellaOxigenoEntity>> botellas;
  final Map<String, ItsEstadoVehiculoEntity> its;
  final RfFiltroFlota filtro;
  final String? error;

  RfEstadoVehiculo estado(VehiculoEntity v) => RfEstadoVehiculo(
    vehiculo: v,
    resumen: resumen[v.id],
    botellas: botellas[v.id] ?? const <BotellaOxigenoEntity>[],
    its: its[v.id],
  );

  /// Vehículos filtrados; los que tienen faltas, primero
  List<RfEstadoVehiculo> get visibles {
    final List<RfEstadoVehiculo> lista = vehiculos.map(estado).where((RfEstadoVehiculo e) {
      return switch (filtro) {
        RfFiltroFlota.todos => true,
        RfFiltroFlota.conFaltas => e.conFaltas,
        RfFiltroFlota.oxigenoBajo => e.oxigenoBajo,
        RfFiltroFlota.itsProxima => e.itsProxima,
      };
    }).toList();
    // sort estable: mantiene el orden de flota dentro de cada gravedad
    mergeSort<RfEstadoVehiculo>(
      lista,
      compare: (RfEstadoVehiculo a, RfEstadoVehiculo b) => a.gravedad.index.compareTo(b.gravedad.index),
    );
    return lista;
  }

  RfFlotaState copyWith({
    CargaJefatura? carga,
    List<VehiculoEntity>? vehiculos,
    Map<String, VehiculoStockResumenEntity>? resumen,
    Map<String, List<BotellaOxigenoEntity>>? botellas,
    Map<String, ItsEstadoVehiculoEntity>? its,
    RfFiltroFlota? filtro,
    String? error,
  }) {
    return RfFlotaState(
      carga: carga ?? this.carga,
      vehiculos: vehiculos ?? this.vehiculos,
      resumen: resumen ?? this.resumen,
      botellas: botellas ?? this.botellas,
      its: its ?? this.its,
      filtro: filtro ?? this.filtro,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, vehiculos, resumen, botellas, its, filtro, error];
}

/// Flota del responsable de farmacia: dotación, oxígeno e ITS de cada vehículo
class RfFlotaCubit extends Cubit<RfFlotaState> {
  RfFlotaCubit(this._flota, this._its) : super(const RfFlotaState());

  final RfFlotaRepository _flota;
  final ItsRepository _its;

  Future<void> cargar() async {
    try {
      final List<VehiculoEntity> vehiculos = ordenarFlota(await _flota.getVehiculos());
      emit(state.copyWith(carga: CargaJefatura.listo, vehiculos: vehiculos));
      // Datos complementarios: si alguno falla, la flota sigue siendo usable
      await Future.wait<void>(<Future<void>>[_cargarResumen(vehiculos), _cargarOxigeno(), _cargarIts()]);
    } catch (e) {
      debugPrint('❌ [RfFlotaCubit] Error al cargar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se ha podido cargar la flota.'));
    }
  }

  void filtrar(RfFiltroFlota filtro) => emit(state.copyWith(filtro: filtro));

  Future<void> _cargarResumen(List<VehiculoEntity> vehiculos) async {
    try {
      final List<VehiculoStockResumenEntity> r = await _flota.getResumenDotacion(vehiculos);
      emit(
        state.copyWith(
          resumen: <String, VehiculoStockResumenEntity>{for (final VehiculoStockResumenEntity e in r) e.vehiculoId: e},
        ),
      );
    } catch (e) {
      debugPrint('⚠️ [RfFlotaCubit] Sin resumen de dotación: $e');
    }
  }

  Future<void> _cargarOxigeno() async {
    try {
      final Map<String, List<BotellaOxigenoEntity>> porVehiculo = <String, List<BotellaOxigenoEntity>>{};
      for (final BotellaOxigenoEntity b in await _flota.getOxigenoFlota()) {
        final String? id = b.vehiculoId;
        if (id != null) {
          porVehiculo.putIfAbsent(id, () => <BotellaOxigenoEntity>[]).add(b);
        }
      }
      emit(state.copyWith(botellas: porVehiculo));
    } catch (e) {
      debugPrint('⚠️ [RfFlotaCubit] Sin estado de oxígeno: $e');
    }
  }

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
}
