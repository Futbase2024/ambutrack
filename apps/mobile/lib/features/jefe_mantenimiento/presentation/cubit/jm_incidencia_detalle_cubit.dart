import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_incidencias_repository.dart';
import 'jm_inicio_cubit.dart';

class JmIncidenciaDetalleState extends Equatable {
  const JmIncidenciaDetalleState({
    this.carga = JmCarga.cargando,
    this.incidencia,
    this.vehiculo,
    this.fotos = const <String>[],
    this.guardando = false,
    this.error,
  });

  final JmCarga carga;
  final IncidenciaVehiculoEntity? incidencia;
  final VehiculoEntity? vehiculo;

  /// URLs firmadas de las fotos
  final List<String> fotos;
  final bool guardando;
  final String? error;

  JmIncidenciaDetalleState copyWith({
    JmCarga? carga,
    IncidenciaVehiculoEntity? incidencia,
    VehiculoEntity? vehiculo,
    List<String>? fotos,
    bool? guardando,
    String? error,
  }) {
    return JmIncidenciaDetalleState(
      carga: carga ?? this.carga,
      incidencia: incidencia ?? this.incidencia,
      vehiculo: vehiculo ?? this.vehiculo,
      fotos: fotos ?? this.fotos,
      guardando: guardando ?? this.guardando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, incidencia, vehiculo, fotos, guardando, error];
}

/// Ficha de una incidencia: datos, fotos, cambio de estado y estado operativo del vehículo
class JmIncidenciaDetalleCubit extends Cubit<JmIncidenciaDetalleState> {
  JmIncidenciaDetalleCubit(this._incidencias, this._flota) : super(const JmIncidenciaDetalleState());

  final JmIncidenciasRepository _incidencias;
  final JmFlotaRepository _flota;

  Future<void> cargar(String id) async {
    try {
      final IncidenciaVehiculoEntity incidencia = await _incidencias.getById(id);
      final VehiculoEntity? vehiculo = await _flota.getVehiculo(incidencia.vehiculoId);
      emit(JmIncidenciaDetalleState(carga: JmCarga.listo, incidencia: incidencia, vehiculo: vehiculo));
      emit(state.copyWith(fotos: await _urlsFotos(incidencia.fotosUrls ?? const <String>[])));
    } catch (e) {
      debugPrint('❌ [JmIncidenciaDetalleCubit] Error al cargar $id: $e');
      emit(const JmIncidenciaDetalleState(carga: JmCarga.error, error: 'No se ha podido cargar la incidencia.'));
    }
  }

  Future<List<String>> _urlsFotos(List<String> rutas) async {
    final List<String> urls = <String>[];
    for (final String ruta in rutas) {
      try {
        urls.add(ruta.startsWith('http') ? ruta : await _incidencias.getUrlFoto(ruta));
      } catch (e) {
        debugPrint('⚠️ [JmIncidenciaDetalleCubit] Foto no disponible ($ruta): $e');
      }
    }
    return urls;
  }

  /// Cambia el estado y guarda la solución aplicada. Devuelve true si se ha guardado.
  Future<bool> actualizar(EstadoIncidencia estado, String solucion) async {
    final IncidenciaVehiculoEntity? actual = state.incidencia;
    if (actual == null) {
      return false;
    }
    emit(state.copyWith(guardando: true));
    final DateTime ahora = DateTime.now();
    final bool cierra = estado == EstadoIncidencia.resuelta || estado == EstadoIncidencia.cerrada;
    final String texto = solucion.trim();
    try {
      final IncidenciaVehiculoEntity guardada = await _incidencias.update(
        actual.copyWith(
          estado: estado,
          solucionAplicada: texto.isEmpty ? null : texto,
          fechaResolucion: cierra ? (actual.fechaResolucion ?? ahora) : null,
          updatedAt: ahora,
        ),
      );
      emit(state.copyWith(incidencia: guardada, guardando: false));
      return true;
    } catch (e) {
      debugPrint('❌ [JmIncidenciaDetalleCubit] Error al actualizar: $e');
      emit(state.copyWith(guardando: false, error: 'No se ha podido actualizar la incidencia.'));
      return false;
    }
  }

  /// Marca el vehículo como operativo (activo) o no operativo (en taller). true si se ha guardado.
  Future<bool> cambiarEstadoVehiculo(VehiculoEstado estado) async {
    final VehiculoEntity? vehiculo = state.vehiculo;
    if (vehiculo == null) {
      return false;
    }
    emit(state.copyWith(guardando: true));
    try {
      final VehiculoEntity guardado = await _flota.updateVehiculo(
        vehiculo.copyWith(estado: estado, updatedAt: DateTime.now()),
      );
      emit(state.copyWith(vehiculo: guardado, guardando: false));
      return true;
    } catch (e) {
      debugPrint('❌ [JmIncidenciaDetalleCubit] Error al cambiar estado del vehículo: $e');
      emit(state.copyWith(guardando: false, error: 'No se ha podido cambiar el estado del vehículo.'));
      return false;
    }
  }
}
