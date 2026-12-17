import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/taller_repository.dart';
import '../utils/taller_formato.dart';

class TallerOrdenesState extends Equatable {
  const TallerOrdenesState({
    this.carga = CargaJefatura.cargando,
    this.ordenes = const <OrdenReparacionEntity>[],
    this.segmento = SegmentoOrdenes.activas,
    this.soloMias = false,
    this.usuarioId,
    this.error,
  });

  final CargaJefatura carga;
  final List<OrdenReparacionEntity> ordenes;
  final SegmentoOrdenes segmento;

  /// Solo las asignadas a [usuarioId] (y las sin asignar, para cogerlas)
  final bool soloMias;
  final String? usuarioId;
  final String? error;

  bool _visiblePorAsignacion(OrdenReparacionEntity o) =>
      !soloMias || o.mecanicoAsignado == null || o.mecanicoAsignado == usuarioId;

  int contar(SegmentoOrdenes s) =>
      ordenes.where((OrdenReparacionEntity o) => s.estados.contains(o.estado) && _visiblePorAsignacion(o)).length;

  List<OrdenReparacionEntity> get visibles => ordenes
      .where((OrdenReparacionEntity o) => segmento.estados.contains(o.estado) && _visiblePorAsignacion(o))
      .toList();

  TallerOrdenesState copyWith({
    CargaJefatura? carga,
    List<OrdenReparacionEntity>? ordenes,
    SegmentoOrdenes? segmento,
    bool? soloMias,
    String? error,
  }) {
    return TallerOrdenesState(
      carga: carga ?? this.carga,
      ordenes: ordenes ?? this.ordenes,
      segmento: segmento ?? this.segmento,
      soloMias: soloMias ?? this.soloMias,
      usuarioId: usuarioId,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, ordenes, segmento, soloMias, usuarioId, error];
}

/// Lista de órdenes de reparación por segmento, con filtro "solo mías"
class TallerOrdenesCubit extends Cubit<TallerOrdenesState> {
  TallerOrdenesCubit(this._repo) : super(const TallerOrdenesState());

  final TallerRepository _repo;

  /// Prepara el filtro inicial (usuario y "solo mías") y carga
  Future<void> iniciar({required String? usuarioId, required bool soloMias, SegmentoOrdenes? segmento}) {
    emit(TallerOrdenesState(usuarioId: usuarioId, soloMias: soloMias, segmento: segmento ?? SegmentoOrdenes.activas));
    return cargar();
  }

  Future<void> cargar() async {
    try {
      final List<OrdenReparacionEntity> ordenes = await _repo.getOrdenes();
      emit(state.copyWith(carga: CargaJefatura.listo, ordenes: ordenes));
    } catch (e) {
      debugPrint('❌ [TallerOrdenesCubit] Error al cargar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se han podido cargar las órdenes.'));
    }
  }

  void elegirSegmento(SegmentoOrdenes s) => emit(state.copyWith(segmento: s));

  void alternarSoloMias() => emit(state.copyWith(soloMias: !state.soloMias));
}
