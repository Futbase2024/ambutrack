import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/domain/repositories/incidencias_servicio_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Estado de la bandeja de incidencias de servicio
class IncidenciasServicioState extends Equatable {
  const IncidenciasServicioState({
    this.pendientes = const <IncidenciaTrasladoEntity>[],
    this.resueltasHoy = const <IncidenciaTrasladoEntity>[],
    this.cargando = true,
    this.error,
  });

  final List<IncidenciaTrasladoEntity> pendientes;
  final List<IncidenciaTrasladoEntity> resueltasHoy;
  final bool cargando;
  final String? error;

  /// IDs de traslados con una incidencia sin resolver
  Set<String> get trasladosConIncidencia =>
      pendientes.map((IncidenciaTrasladoEntity i) => i.trasladoId).toSet();

  IncidenciasServicioState copyWith({
    List<IncidenciaTrasladoEntity>? pendientes,
    List<IncidenciaTrasladoEntity>? resueltasHoy,
    bool? cargando,
    String? error,
    bool limpiarError = false,
  }) {
    return IncidenciasServicioState(
      pendientes: pendientes ?? this.pendientes,
      resueltasHoy: resueltasHoy ?? this.resueltasHoy,
      cargando: cargando ?? this.cargando,
      error: limpiarError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => <Object?>[pendientes, resueltasHoy, cargando, error];
}

/// Bandeja en tiempo real de incidencias reportadas por los conductores
class IncidenciasServicioCubit extends Cubit<IncidenciasServicioState> {
  IncidenciasServicioCubit(this._repository) : super(const IncidenciasServicioState());

  final IncidenciasServicioRepository _repository;
  StreamSubscription<List<IncidenciaTrasladoEntity>>? _sub;

  IncidenciasServicioRepository get repository => _repository;

  /// [conResueltas]: además carga las resueltas de hoy (solo la bandeja)
  void iniciar({bool conResueltas = true}) {
    if (_sub != null) {
      return;
    }
    _sub = _repository.watchPendientes().listen(
      (List<IncidenciaTrasladoEntity> lista) {
        if (isClosed) {
          return;
        }
        emit(state.copyWith(pendientes: lista, cargando: false, limpiarError: true));
        if (conResueltas) {
          unawaited(_cargarResueltas());
        }
      },
      onError: (Object e) {
        debugPrint('❌ IncidenciasServicioCubit: $e');
        if (!isClosed) {
          emit(state.copyWith(cargando: false, error: 'No se pudieron cargar las incidencias'));
        }
      },
    );
  }

  Future<void> recargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final List<IncidenciaTrasladoEntity> lista = await _repository.getPendientes();
      if (isClosed) {
        return;
      }
      emit(state.copyWith(pendientes: lista, cargando: false, limpiarError: true));
      await _cargarResueltas();
    } catch (e) {
      debugPrint('❌ IncidenciasServicioCubit.recargar: $e');
      if (!isClosed) {
        emit(state.copyWith(cargando: false, error: 'No se pudieron cargar las incidencias'));
      }
    }
  }

  Future<void> resolver({
    required IncidenciaTrasladoEntity incidencia,
    required ResolucionIncidenciaTraslado resolucion,
    String? mensaje,
    bool incluirVuelta = false,
    String? nuevaHora,
  }) async {
    await _repository.resolver(
      incidenciaId: incidencia.id,
      resolucion: resolucion,
      mensaje: mensaje,
      incluirVuelta: incluirVuelta,
      nuevaHora: nuevaHora,
    );
    await recargar();
  }

  /// Coordinación registra una incidencia (p. ej. aviso telefónico). Devuelve el id.
  Future<String> registrar({
    required String id,
    required String trasladoId,
    required String motivoId,
    String? nota,
  }) async {
    final String nuevoId = await _repository.registrarPorCoordinacion(
      id: id,
      trasladoId: trasladoId,
      motivoId: motivoId,
      nota: nota,
    );
    await recargar();
    return nuevoId;
  }

  /// Cierra una incidencia pendiente como registrada por error
  Future<void> marcarComoError({required IncidenciaTrasladoEntity incidencia, String? motivo}) async {
    await _repository.marcarComoError(incidenciaId: incidencia.id, motivo: motivo);
    await recargar();
  }

  /// Coordinación corrige motivo/nota de una incidencia pendiente
  Future<void> editar({required IncidenciaTrasladoEntity incidencia, required String motivoId, String? nota}) async {
    await _repository.actualizarPorCoordinacion(incidenciaId: incidencia.id, motivoId: motivoId, nota: nota);
    await recargar();
  }

  /// Deshace la decisión y reabre la incidencia
  Future<({int restaurados, int omitidos})> revertir({
    required IncidenciaTrasladoEntity incidencia,
    String? motivo,
  }) async {
    final ({int restaurados, int omitidos}) r = await _repository.revertir(incidenciaId: incidencia.id, motivo: motivo);
    await recargar();
    return r;
  }

  Future<void> _cargarResueltas() async {
    final DateTime hoy = DateTime.now();
    final DateTime desde = DateTime(hoy.year, hoy.month, hoy.day);
    try {
      final List<IncidenciaTrasladoEntity> lista = await _repository.getByRangoFechas(
        desde: desde,
        hasta: desde.add(const Duration(days: 1)),
      );
      if (isClosed) {
        return;
      }
      emit(state.copyWith(
        resueltasHoy: lista.where((IncidenciaTrasladoEntity i) => !i.pendiente).toList(),
      ));
    } catch (e) {
      debugPrint('⚠️ IncidenciasServicioCubit resueltas: $e');
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
