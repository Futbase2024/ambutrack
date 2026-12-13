import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/jt_incidencias_repository.dart';
import '../../domain/repositories/jt_recursos_repository.dart';
import '../../domain/repositories/jt_traslados_repository.dart';
import '../utils/jt_formato.dart';

class JtTrasladoDetalleState extends Equatable {
  const JtTrasladoDetalleState({
    this.carga = CargaJefatura.cargando,
    this.traslado,
    this.historial = const <HistorialEstadoEntity>[],
    this.incidencias = const <IncidenciaTrasladoEntity>[],
    this.conductor,
    this.procesando = false,
    this.error,
  });

  final CargaJefatura carga;
  final TrasladoEntity? traslado;
  final List<HistorialEstadoEntity> historial;
  final List<IncidenciaTrasladoEntity> incidencias;

  /// Nombre del conductor en MAYÚSCULAS
  final String? conductor;

  /// Hay una acción (asignar, desasignar, cancelar) en marcha
  final bool procesando;
  final String? error;

  JtTrasladoDetalleState copyWith({bool? procesando}) {
    return JtTrasladoDetalleState(
      carga: carga,
      traslado: traslado,
      historial: historial,
      incidencias: incidencias,
      conductor: conductor,
      procesando: procesando ?? this.procesando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, traslado, historial, incidencias, conductor, procesando, error];
}

/// Ficha de un traslado con las acciones de tráfico (asignar, desasignar, cancelar)
class JtTrasladoDetalleCubit extends Cubit<JtTrasladoDetalleState> {
  JtTrasladoDetalleCubit(this._traslados, this._incidencias, this._recursos) : super(const JtTrasladoDetalleState());

  final JtTrasladosRepository _traslados;
  final JtIncidenciasRepository _incidencias;
  final JtRecursosRepository _recursos;

  Future<void> cargar(String id) async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _traslados.getById(id),
        _traslados.getHistorial(id),
        _incidencias.getByTraslado(id).catchError((Object e) {
          debugPrint('⚠️ [JtTrasladoDetalleCubit] Incidencias: $e');
          return <IncidenciaTrasladoEntity>[];
        }),
      ]);
      final TrasladoEntity t = r[0] as TrasladoEntity;
      final String? idConductor = t.idPersonalConductor;
      final TPersonalEntity? p = idConductor == null ? null : await _recursos.getPersonal(idConductor);
      if (isClosed) {
        return;
      }
      emit(
        JtTrasladoDetalleState(
          carga: CargaJefatura.listo,
          traslado: t,
          historial: r[1] as List<HistorialEstadoEntity>,
          incidencias: r[2] as List<IncidenciaTrasladoEntity>,
          conductor: p?.nombreCompleto.toUpperCase(),
        ),
      );
    } catch (e) {
      debugPrint('❌ [JtTrasladoDetalleCubit] Error al cargar: $e');
      if (!isClosed) {
        emit(const JtTrasladoDetalleState(carga: CargaJefatura.error, error: 'No se ha podido cargar el traslado.'));
      }
    }
  }

  /// Asigna conductor y vehículo. Devuelve el error para el usuario o null si ha ido bien
  Future<String?> asignar({required String idConductor, required VehiculoEntity vehiculo}) {
    return _accion(
      'asignar el traslado',
      (String id) => _traslados.asignar(
        id: id,
        idConductor: idConductor,
        idVehiculo: vehiculo.id,
        matriculaVehiculo: vehiculo.matricula,
      ),
    );
  }

  /// Quita conductor y vehículo (el traslado vuelve a pendiente)
  Future<String?> desasignar() => _accion('desasignar el traslado', _traslados.desasignar);

  /// Cancela el traslado con [motivo]
  Future<String?> cancelar({required String motivo, required String usuarioId}) {
    return _accion(
      'cancelar el traslado',
      (String id) => _traslados.cancelar(id: id, motivo: motivo, usuarioId: usuarioId),
    );
  }

  Future<String?> _accion(String nombre, Future<Object> Function(String id) operacion) async {
    final String? id = state.traslado?.id;
    if (id == null || state.procesando) {
      return null;
    }
    emit(state.copyWith(procesando: true));
    try {
      await operacion(id);
      await cargar(id);
      return null;
    } catch (e) {
      debugPrint('❌ [JtTrasladoDetalleCubit] No se pudo $nombre: $e');
      if (!isClosed) {
        emit(state.copyWith(procesando: false));
      }
      return mensajeErrorTrafico(e, accion: nombre);
    }
  }
}
