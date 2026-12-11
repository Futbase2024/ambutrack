import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Filtro de la vista de oxígeno de la flota
enum FiltroOxigeno {
  bajas('Bajas (≤ 25 %)'),
  medias('Por debajo del 50 %'),
  sinLectura('Sin lectura'),
  todas('Todas');

  const FiltroOxigeno(this.label);

  final String label;

  bool acepta(BotellaOxigenoEntity b) {
    final int? nivel = b.nivelPct;
    switch (this) {
      case FiltroOxigeno.bajas:
        return nivel != null && nivel <= BotellaOxigenoEntity.umbralBajo;
      case FiltroOxigeno.medias:
        return nivel != null && nivel < BotellaOxigenoEntity.umbralMedio;
      case FiltroOxigeno.sinLectura:
        return nivel == null;
      case FiltroOxigeno.todas:
        return true;
    }
  }
}

/// Botellas de un vehículo agrupadas para la vista de flota
class VehiculoOxigeno extends Equatable {
  const VehiculoOxigeno({required this.vehiculoId, required this.matricula, this.numeroInterno, required this.botellas});

  final String vehiculoId;
  final String matricula;
  final String? numeroInterno;
  final List<BotellaOxigenoEntity> botellas;

  /// Nivel más bajo leído (null si ninguna botella tiene lectura)
  int? get nivelMinimo {
    final List<int> niveles = botellas.map((BotellaOxigenoEntity b) => b.nivelPct).whereType<int>().toList();
    return niveles.isEmpty ? null : niveles.reduce((int a, int b) => a < b ? a : b);
  }

  @override
  List<Object?> get props => <Object?>[vehiculoId, botellas];
}

/// Estado de la vista de oxígeno de la flota
class OxigenoFlotaState extends Equatable {
  const OxigenoFlotaState({
    this.cargando = true,
    this.botellas = const <BotellaOxigenoEntity>[],
    this.filtro = FiltroOxigeno.bajas,
    this.busqueda = '',
    this.error,
  });

  final bool cargando;
  final List<BotellaOxigenoEntity> botellas;
  final FiltroOxigeno filtro;
  final String busqueda;
  final String? error;

  int get totalVehiculos => botellas.map((BotellaOxigenoEntity b) => b.vehiculoId).toSet().length;

  int contar(FiltroOxigeno f) => botellas.where(f.acepta).length;

  /// Vehículos con alguna botella que pasa el filtro y la búsqueda; los de nivel más bajo primero
  List<VehiculoOxigeno> get vehiculos {
    final String q = busqueda.trim().toUpperCase();
    final Map<String, List<BotellaOxigenoEntity>> grupos = <String, List<BotellaOxigenoEntity>>{};
    for (final BotellaOxigenoEntity b in botellas) {
      final String texto = '${b.matricula ?? ''} ${b.numeroInterno ?? ''}'.toUpperCase();
      if (filtro.acepta(b) && (q.isEmpty || texto.contains(q))) {
        grupos.putIfAbsent(b.vehiculoId ?? '', () => <BotellaOxigenoEntity>[]).add(b);
      }
    }
    final List<VehiculoOxigeno> lista = grupos.entries
        .map(
          (MapEntry<String, List<BotellaOxigenoEntity>> e) => VehiculoOxigeno(
            vehiculoId: e.key,
            matricula: e.value.first.matricula ?? '—',
            numeroInterno: e.value.first.numeroInterno,
            botellas: e.value,
          ),
        )
        .toList()
      ..sort((VehiculoOxigeno a, VehiculoOxigeno b) {
        final int c = (a.nivelMinimo ?? 999).compareTo(b.nivelMinimo ?? 999);
        return c != 0 ? c : a.matricula.compareTo(b.matricula);
      });
    return lista;
  }

  OxigenoFlotaState copyWith({
    bool? cargando,
    List<BotellaOxigenoEntity>? botellas,
    FiltroOxigeno? filtro,
    String? busqueda,
    String? error,
  }) {
    return OxigenoFlotaState(
      cargando: cargando ?? this.cargando,
      botellas: botellas ?? this.botellas,
      filtro: filtro ?? this.filtro,
      busqueda: busqueda ?? this.busqueda,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[cargando, botellas, filtro, busqueda, error];
}

/// Niveles de oxígeno de toda la flota (lecturas hechas desde el móvil)
class OxigenoFlotaCubit extends Cubit<OxigenoFlotaState> {
  OxigenoFlotaCubit(this._repository) : super(const OxigenoFlotaState());

  final ReposicionRepository _repository;

  Future<void> cargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final List<BotellaOxigenoEntity> botellas = await _repository.getEstadoOxigenoFlota();
      if (!isClosed) {
        emit(state.copyWith(cargando: false, botellas: botellas));
      }
    } catch (e) {
      debugPrint('❌ OxigenoFlotaCubit: error al cargar - $e');
      if (!isClosed) {
        emit(state.copyWith(cargando: false, error: 'No se pudieron cargar los niveles de oxígeno'));
      }
    }
  }

  void cambiarFiltro(FiltroOxigeno filtro) => emit(state.copyWith(filtro: filtro));

  void buscar(String texto) => emit(state.copyWith(busqueda: texto));
}
