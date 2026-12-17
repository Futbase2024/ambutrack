import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/caducidad_farmacia.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/repositories/control_farmacia_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum FiltroDetalleFarmacia {
  todas('Todas'),
  faltas('A cero'),
  caducan('Caducan ≤ 3 meses'),
  ajustadas('Ajustadas');

  const FiltroDetalleFarmacia(this.etiqueta);

  final String etiqueta;
}

/// Página "Control de farmacia": historial de revisiones y detalle de la elegida
class ControlFarmaciaState extends Equatable {
  const ControlFarmaciaState({
    this.cargando = true,
    this.revisiones = const <RevisionFarmaciaEntity>[],
    this.seleccionadaId,
    this.lineas = const <RevisionFarmaciaLineaEntity>[],
    this.cargandoLineas = false,
    this.filtro = FiltroDetalleFarmacia.todas,
    this.error,
  });

  final bool cargando;
  final List<RevisionFarmaciaEntity> revisiones;
  final String? seleccionadaId;
  final List<RevisionFarmaciaLineaEntity> lineas;
  final bool cargandoLineas;
  final FiltroDetalleFarmacia filtro;
  final String? error;

  RevisionFarmaciaEntity? get seleccionada =>
      revisiones.where((RevisionFarmaciaEntity r) => r.id == seleccionadaId).firstOrNull;

  /// Peor situación de caducidad de una línea con unidades
  static EstadoCaducidad? caducidadDe(RevisionFarmaciaLineaEntity l) =>
      l.cantidadContada > 0 ? CaducidadFarmacia.peor(l.caducidades) : null;

  int contarCaducidad(EstadoCaducidad estado) =>
      lineas.where((RevisionFarmaciaLineaEntity l) => caducidadDe(l) == estado).length;

  List<RevisionFarmaciaLineaEntity> get faltas =>
      lineas.where((RevisionFarmaciaLineaEntity l) => l.cantidadContada == 0).toList();

  List<RevisionFarmaciaLineaEntity> get visibles => lineas.where((RevisionFarmaciaLineaEntity l) {
    return switch (filtro) {
      FiltroDetalleFarmacia.todas => true,
      FiltroDetalleFarmacia.faltas => l.cantidadContada == 0,
      FiltroDetalleFarmacia.caducan => (caducidadDe(l)?.index ?? 99) <= EstadoCaducidad.proxima.index,
      FiltroDetalleFarmacia.ajustadas => l.ajustada,
    };
  }).toList();

  ControlFarmaciaState copyWith({
    bool? cargando,
    List<RevisionFarmaciaEntity>? revisiones,
    String? seleccionadaId,
    List<RevisionFarmaciaLineaEntity>? lineas,
    bool? cargandoLineas,
    FiltroDetalleFarmacia? filtro,
    String? error,
  }) {
    return ControlFarmaciaState(
      cargando: cargando ?? this.cargando,
      revisiones: revisiones ?? this.revisiones,
      seleccionadaId: seleccionadaId ?? this.seleccionadaId,
      lineas: lineas ?? this.lineas,
      cargandoLineas: cargandoLineas ?? this.cargandoLineas,
      filtro: filtro ?? this.filtro,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[cargando, revisiones, seleccionadaId, lineas, cargandoLineas, filtro, error];
}

class ControlFarmaciaCubit extends Cubit<ControlFarmaciaState> {
  ControlFarmaciaCubit(this._repository) : super(const ControlFarmaciaState());

  final ControlFarmaciaRepository _repository;

  /// Carga el historial y abre la revisión indicada (o la más reciente)
  Future<void> cargar({String? abrir}) async {
    emit(state.copyWith(cargando: true));
    try {
      final List<RevisionFarmaciaEntity> revisiones = await _repository.getRevisiones();
      final String? id = abrir ?? state.seleccionadaId ?? revisiones.firstOrNull?.id;
      emit(ControlFarmaciaState(cargando: false, revisiones: revisiones, filtro: state.filtro));
      if (id != null) {
        await seleccionar(id);
      }
    } on Exception catch (e) {
      debugPrint('❌ ControlFarmaciaCubit.cargar: $e');
      emit(state.copyWith(cargando: false, error: e.toString()));
    }
  }

  Future<void> seleccionar(String revisionId) async {
    emit(state.copyWith(seleccionadaId: revisionId, cargandoLineas: true));
    try {
      final List<RevisionFarmaciaLineaEntity> lineas = await _repository.getLineas(revisionId);
      if (state.seleccionadaId == revisionId) {
        emit(state.copyWith(lineas: lineas, cargandoLineas: false));
      }
    } on Exception catch (e) {
      debugPrint('❌ ControlFarmaciaCubit.seleccionar: $e');
      emit(state.copyWith(cargandoLineas: false, error: e.toString()));
    }
  }

  void cambiarFiltro(FiltroDetalleFarmacia filtro) => emit(state.copyWith(filtro: filtro));
}
