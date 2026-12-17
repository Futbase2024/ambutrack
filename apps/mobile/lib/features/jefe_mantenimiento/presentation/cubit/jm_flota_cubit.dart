import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_incidencias_repository.dart';
import '../utils/jm_formato.dart';

/// Filtro por estado operativo de la lista de flota
enum FiltroFlota {
  todos('Todos'),
  operativo('Operativo'),
  enTaller('En taller'),
  baja('De baja');

  const FiltroFlota(this.etiqueta);

  final String etiqueta;

  bool admite(VehiculoEstado e) => switch (this) {
    FiltroFlota.todos => true,
    FiltroFlota.operativo => e == VehiculoEstado.activo,
    FiltroFlota.enTaller => e == VehiculoEstado.mantenimiento || e == VehiculoEstado.reparacion,
    FiltroFlota.baja => e == VehiculoEstado.baja,
  };
}

class JmFlotaState extends Equatable {
  const JmFlotaState({
    this.carga = CargaJefatura.cargando,
    this.vehiculos = const <VehiculoEntity>[],
    this.abiertasPorVehiculo = const <String, int>{},
    this.busqueda = '',
    this.filtro = FiltroFlota.todos,
    this.error,
  });

  final CargaJefatura carga;
  final List<VehiculoEntity> vehiculos;

  /// Incidencias sin resolver por ID de vehículo
  final Map<String, int> abiertasPorVehiculo;
  final String busqueda;
  final FiltroFlota filtro;
  final String? error;

  /// Vehículos que casan con la búsqueda (indicativo, matrícula, tipo, marca o modelo)
  List<VehiculoEntity> get visibles {
    final String q = busqueda.trim().toLowerCase();
    final Iterable<VehiculoEntity> porEstado = vehiculos.where((VehiculoEntity v) => filtro.admite(v.estado));
    if (q.isEmpty) {
      return porEstado.toList();
    }
    return porEstado.where((VehiculoEntity v) {
      final String texto = '${etiquetaVehiculo(v)} ${v.tipoVehiculo} ${v.marca} ${v.modelo}'.toLowerCase();
      return texto.contains(q);
    }).toList();
  }

  /// Vehículos de un filtro de estado (sin aplicar la búsqueda)
  int contar(FiltroFlota f) => vehiculos.where((VehiculoEntity v) => f.admite(v.estado)).length;

  JmFlotaState copyWith({
    CargaJefatura? carga,
    List<VehiculoEntity>? vehiculos,
    Map<String, int>? abiertasPorVehiculo,
    String? busqueda,
    FiltroFlota? filtro,
    String? error,
  }) {
    return JmFlotaState(
      carga: carga ?? this.carga,
      vehiculos: vehiculos ?? this.vehiculos,
      abiertasPorVehiculo: abiertasPorVehiculo ?? this.abiertasPorVehiculo,
      busqueda: busqueda ?? this.busqueda,
      filtro: filtro ?? this.filtro,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, vehiculos, abiertasPorVehiculo, busqueda, filtro, error];
}

/// Lista de la flota con buscador; las bajas al final
class JmFlotaCubit extends Cubit<JmFlotaState> {
  JmFlotaCubit(this._flota, this._incidencias) : super(const JmFlotaState());

  final JmFlotaRepository _flota;
  final JmIncidenciasRepository _incidencias;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[_flota.getVehiculos(), _incidencias.getAll()]);
      final List<VehiculoEntity> vehiculos = List<VehiculoEntity>.of(r[0] as List<VehiculoEntity>)
        ..sort((VehiculoEntity a, VehiculoEntity b) {
          final int baja = (a.estado == VehiculoEstado.baja ? 1 : 0).compareTo(b.estado == VehiculoEstado.baja ? 1 : 0);
          return baja != 0 ? baja : etiquetaVehiculo(a).compareTo(etiquetaVehiculo(b));
        });
      final Map<String, int> abiertas = <String, int>{};
      for (final IncidenciaVehiculoEntity i in (r[1] as List<IncidenciaVehiculoEntity>).where(incidenciaAbierta)) {
        abiertas[i.vehiculoId] = (abiertas[i.vehiculoId] ?? 0) + 1;
      }
      emit(state.copyWith(carga: CargaJefatura.listo, vehiculos: vehiculos, abiertasPorVehiculo: abiertas));
    } catch (e) {
      debugPrint('❌ [JmFlotaCubit] Error al cargar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se ha podido cargar la flota.'));
    }
  }

  void buscar(String texto) => emit(state.copyWith(busqueda: texto));

  void filtrar(FiltroFlota filtro) => emit(state.copyWith(filtro: filtro));
}
