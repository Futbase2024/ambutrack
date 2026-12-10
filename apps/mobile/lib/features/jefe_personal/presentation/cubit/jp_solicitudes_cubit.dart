import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jefatura_personal_repository.dart';
import 'jp_carga_state.dart';

/// Estado de la bandeja de solicitudes
class JpSolicitudesState extends Equatable {
  const JpSolicitudesState({
    this.estado = EstadoSolicitudPersonal.pendiente,
    this.carga = const JpCargaState<List<SolicitudPersonalEntity>>(),
    this.procesandoId,
  });

  final EstadoSolicitudPersonal estado;
  final JpCargaState<List<SolicitudPersonalEntity>> carga;

  /// Solicitud que se está aprobando/rechazando (desactiva sus botones)
  final String? procesandoId;

  JpSolicitudesState copyWith({
    EstadoSolicitudPersonal? estado,
    JpCargaState<List<SolicitudPersonalEntity>>? carga,
    String? procesandoId,
    bool limpiarProcesando = false,
  }) {
    return JpSolicitudesState(
      estado: estado ?? this.estado,
      carga: carga ?? this.carga,
      procesandoId: limpiarProcesando ? null : (procesandoId ?? this.procesandoId),
    );
  }

  @override
  List<Object?> get props => <Object?>[estado, carga, procesandoId];
}

/// Solicitudes de vacaciones y ausencias: listar por estado y resolver
class JpSolicitudesCubit extends Cubit<JpSolicitudesState> {
  JpSolicitudesCubit(this._repository) : super(const JpSolicitudesState());

  final JefaturaPersonalRepository _repository;

  Future<void> cargar([EstadoSolicitudPersonal? estado]) async {
    final EstadoSolicitudPersonal e = estado ?? state.estado;
    emit(state.copyWith(estado: e, carga: e == state.estado ? state.carga.recargando() : const JpCargaState()));
    try {
      final List<SolicitudPersonalEntity> lista = await _repository.getSolicitudes(e);
      if (e == state.estado) {
        emit(state.copyWith(carga: state.carga.conDatos(lista)));
      }
    } catch (err) {
      debugPrint('❌ JpSolicitudesCubit: $err');
      emit(state.copyWith(carga: state.carga.conError(jpMensajeError(err))));
    }
  }

  /// Aprueba o rechaza. Devuelve null si va bien o el mensaje de error.
  Future<String?> resolver(SolicitudPersonalEntity s, {required bool aprobar, String? motivo}) async {
    emit(state.copyWith(procesandoId: s.id));
    try {
      await _repository.resolverSolicitud(tipo: s.tipo, id: s.id, aprobar: aprobar, motivo: motivo);
      emit(state.copyWith(limpiarProcesando: true));
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ JpSolicitudesCubit.resolver: $e');
      emit(state.copyWith(limpiarProcesando: true));
      return jpMensajeError(e);
    }
  }
}
