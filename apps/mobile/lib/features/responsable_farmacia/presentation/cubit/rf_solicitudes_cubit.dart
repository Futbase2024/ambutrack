import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/rf_reposicion_repository.dart';

class RfSolicitudesState extends Equatable {
  const RfSolicitudesState({
    this.cargando = true,
    this.solicitudes = const <SolicitudReposicionEntity>[],
    this.procesando = false,
    this.error,
  });

  final bool cargando;

  /// Pendientes primero; luego las resueltas más recientes
  final List<SolicitudReposicionEntity> solicitudes;
  final bool procesando;
  final String? error;

  List<SolicitudReposicionEntity> get pendientes =>
      solicitudes.where((SolicitudReposicionEntity s) => s.pendiente).toList();

  RfSolicitudesState copyWith({
    bool? cargando,
    List<SolicitudReposicionEntity>? solicitudes,
    bool? procesando,
    String? error,
  }) => RfSolicitudesState(
    cargando: cargando ?? this.cargando,
    solicitudes: solicitudes ?? this.solicitudes,
    procesando: procesando ?? this.procesando,
    error: error,
  );

  @override
  List<Object?> get props => <Object?>[cargando, solicitudes, procesando, error];
}

/// Bandeja de solicitudes de reposición: servir (FEFO) o rechazar
class RfSolicitudesCubit extends Cubit<RfSolicitudesState> {
  RfSolicitudesCubit(this._repository) : super(const RfSolicitudesState());

  final RfReposicionRepository _repository;

  Future<void> cargar() async {
    try {
      final List<SolicitudReposicionEntity> todas = await _repository.getSolicitudes();
      final List<SolicitudReposicionEntity> ordenadas = <SolicitudReposicionEntity>[
        ...todas.where((SolicitudReposicionEntity s) => s.pendiente),
        ...todas.where((SolicitudReposicionEntity s) => !s.pendiente).take(10),
      ];
      emit(state.copyWith(cargando: false, solicitudes: ordenadas));
    } catch (e) {
      debugPrint('❌ [RfSolicitudesCubit] $e');
      emit(state.copyWith(cargando: false, error: ErrorMapper.mensaje(e, accion: 'cargar las solicitudes')));
    }
  }

  /// Lotes del almacén para servir un producto (FEFO primero)
  Future<List<LoteAlmacenEntity>> lotesAlmacen(String productoId) => _repository.getLotesAlmacen(productoId);

  /// Devuelve null si fue bien o el mensaje de error
  Future<String?> servir({
    required SolicitudReposicionEntity solicitud,
    required LoteAlmacenEntity lote,
    required int cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  }) => _ejecutar(
    () => _repository.servir(
      solicitudId: solicitud.id,
      stockId: lote.stockId,
      cantidad: cantidad,
      motivoNoFefo: motivoNoFefo,
      retirarCaducado: retirarCaducado,
    ),
    'servir la solicitud',
  );

  Future<String?> rechazar(SolicitudReposicionEntity solicitud, String motivo) =>
      _ejecutar(() => _repository.rechazar(solicitudId: solicitud.id, motivo: motivo), 'rechazar la solicitud');

  /// Servida sin movimiento de almacén, con la nota de cómo se atendió
  Future<String?> atenderSinAlmacen(SolicitudReposicionEntity solicitud, String nota) => _ejecutar(
    () => _repository.atenderSinAlmacen(solicitudId: solicitud.id, nota: nota),
    'atender la solicitud',
  );

  Future<String?> _ejecutar(Future<void> Function() accion, String descripcion) async {
    emit(state.copyWith(procesando: true));
    try {
      await accion();
      emit(state.copyWith(procesando: false));
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ [RfSolicitudesCubit] $descripcion: $e');
      emit(state.copyWith(procesando: false));
      return ErrorMapper.mensaje(e, accion: descripcion);
    }
  }
}
