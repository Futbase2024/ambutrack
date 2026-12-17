import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_incidencias_repository.dart';

class JmIncidenciaDetalleState extends Equatable {
  const JmIncidenciaDetalleState({
    this.carga = CargaJefatura.cargando,
    this.incidencia,
    this.vehiculo,
    this.fotos = const <String>[],
    this.historial = const <CambioEstadoIncidenciaEntity>[],
    this.guardando = false,
    this.error,
  });

  final CargaJefatura carga;
  final IncidenciaVehiculoEntity? incidencia;
  final VehiculoEntity? vehiculo;

  /// URLs firmadas de las fotos
  final List<String> fotos;

  /// Cambios de estado (quién y cuándo), más antiguo primero
  final List<CambioEstadoIncidenciaEntity> historial;
  final bool guardando;
  final String? error;

  JmIncidenciaDetalleState copyWith({
    CargaJefatura? carga,
    IncidenciaVehiculoEntity? incidencia,
    VehiculoEntity? vehiculo,
    List<String>? fotos,
    List<CambioEstadoIncidenciaEntity>? historial,
    bool? guardando,
    String? error,
  }) {
    return JmIncidenciaDetalleState(
      carga: carga ?? this.carga,
      incidencia: incidencia ?? this.incidencia,
      vehiculo: vehiculo ?? this.vehiculo,
      fotos: fotos ?? this.fotos,
      historial: historial ?? this.historial,
      guardando: guardando ?? this.guardando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, incidencia, vehiculo, fotos, historial, guardando, error];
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
      emit(JmIncidenciaDetalleState(carga: CargaJefatura.listo, incidencia: incidencia, vehiculo: vehiculo));
      await _cargarHistorial(id);
      emit(state.copyWith(fotos: await _urlsFotos(incidencia.fotosUrls ?? const <String>[])));
    } catch (e) {
      debugPrint('❌ [JmIncidenciaDetalleCubit] Error al cargar $id: $e');
      emit(const JmIncidenciaDetalleState(carga: CargaJefatura.error, error: 'No se ha podido cargar la incidencia.'));
    }
  }

  Future<void> _cargarHistorial(String id) async {
    try {
      emit(state.copyWith(historial: await _incidencias.getHistorial(id)));
    } catch (e) {
      // La línea de tiempo es informativa: si falla, la ficha sigue siendo usable
      debugPrint('⚠️ [JmIncidenciaDetalleCubit] Historial no disponible: $e');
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

  /// Cambia el estado (y opcionalmente solución y coste). Devuelve true si se ha guardado.
  Future<bool> actualizar(EstadoIncidencia estado, {String? solucion, double? coste}) async {
    final IncidenciaVehiculoEntity? actual = state.incidencia;
    if (actual == null) {
      return false;
    }
    emit(state.copyWith(guardando: true));
    final DateTime ahora = DateTime.now();
    final bool cierra = estado == EstadoIncidencia.resuelta || estado == EstadoIncidencia.cerrada;
    final String texto = (solucion ?? actual.solucionAplicada ?? '').trim();
    try {
      final IncidenciaVehiculoEntity guardada = await _incidencias.update(
        actual.copyWith(
          estado: estado,
          solucionAplicada: texto.isEmpty ? null : texto,
          costoReparacion: coste ?? actual.costoReparacion,
          fechaResolucion: cierra ? (actual.fechaResolucion ?? ahora) : null,
          updatedAt: ahora,
        ),
      );
      emit(state.copyWith(incidencia: guardada, guardando: false));
      await _cargarHistorial(actual.id);
      return true;
    } catch (e) {
      debugPrint('❌ [JmIncidenciaDetalleCubit] Error al actualizar: $e');
      emit(state.copyWith(guardando: false, error: 'No se ha podido actualizar la incidencia.'));
      return false;
    }
  }

  /// Asigna la avería a un mecánico o jefe de mantenimiento. true si se ha guardado.
  Future<bool> asignar(String usuarioId) async {
    final IncidenciaVehiculoEntity? actual = state.incidencia;
    if (actual == null) {
      return false;
    }
    emit(state.copyWith(guardando: true));
    try {
      final IncidenciaVehiculoEntity guardada = await _incidencias.update(
        actual.copyWith(asignadoA: usuarioId, updatedAt: DateTime.now()),
      );
      emit(state.copyWith(incidencia: guardada, guardando: false));
      return true;
    } catch (e) {
      debugPrint('❌ [JmIncidenciaDetalleCubit] Error al asignar: $e');
      emit(state.copyWith(guardando: false, error: 'No se ha podido asignar la incidencia.'));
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
