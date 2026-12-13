import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/jt_incidencias_repository.dart';
import '../utils/jt_formato.dart';

/// Decisión de coordinación sobre una incidencia de servicio
class JtDecision extends Equatable {
  const JtDecision({required this.resolucion, this.mensaje, this.incluirVuelta = false, this.nuevaHora});

  final ResolucionIncidenciaTraslado resolucion;
  final String? mensaje;
  final bool incluirVuelta;

  /// "HH:mm" (solo al reprogramar)
  final String? nuevaHora;

  @override
  List<Object?> get props => <Object?>[resolucion, mensaje, incluirVuelta, nuevaHora];
}

class JtIncidenciasState extends Equatable {
  const JtIncidenciasState({
    this.carga = CargaJefatura.cargando,
    this.incidencias = const <IncidenciaTrasladoEntity>[],
    this.procesando = false,
    this.error,
  });

  final CargaJefatura carga;

  /// Sin resolver: abiertas primero y, dentro, las más antiguas
  final List<IncidenciaTrasladoEntity> incidencias;
  final bool procesando;
  final String? error;

  int get abiertas =>
      incidencias.where((IncidenciaTrasladoEntity i) => i.estado == EstadoIncidenciaTraslado.abierta).length;

  @override
  List<Object?> get props => <Object?>[carga, incidencias, procesando, error];
}

/// Incidencias de servicio pendientes y decisión de coordinación (RPC)
class JtIncidenciasCubit extends Cubit<JtIncidenciasState> {
  JtIncidenciasCubit(this._incidencias) : super(const JtIncidenciasState());

  final JtIncidenciasRepository _incidencias;

  Future<void> cargar() async {
    try {
      final List<IncidenciaTrasladoEntity> lista = List<IncidenciaTrasladoEntity>.of(await _incidencias.getPendientes())
        ..sort(_orden);
      if (!isClosed) {
        emit(JtIncidenciasState(carga: CargaJefatura.listo, incidencias: lista));
      }
    } catch (e) {
      debugPrint('❌ [JtIncidenciasCubit] Error al cargar: $e');
      if (!isClosed) {
        emit(
          JtIncidenciasState(
            carga: CargaJefatura.error,
            incidencias: state.incidencias,
            error: 'No se han podido cargar las incidencias.',
          ),
        );
      }
    }
  }

  /// Aplica la decisión. Devuelve el error para el usuario o null si ha ido bien
  Future<String?> resolver(IncidenciaTrasladoEntity incidencia, JtDecision d) async {
    if (state.procesando) {
      return null;
    }
    emit(JtIncidenciasState(carga: state.carga, incidencias: state.incidencias, procesando: true));
    try {
      await _incidencias.resolver(
        incidenciaId: incidencia.id,
        resolucion: d.resolucion,
        mensaje: d.mensaje,
        incluirVuelta: d.incluirVuelta,
        nuevaHora: d.nuevaHora,
      );
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ [JtIncidenciasCubit] No se pudo resolver ${incidencia.id}: $e');
      if (!isClosed) {
        emit(JtIncidenciasState(carga: state.carga, incidencias: state.incidencias));
      }
      return mensajeErrorTrafico(e, accion: 'aplicar la decisión');
    }
  }

  static int _orden(IncidenciaTrasladoEntity a, IncidenciaTrasladoEntity b) {
    final int e = a.estado.index.compareTo(b.estado.index);
    return e != 0 ? e : a.fechaReporte.compareTo(b.fechaReporte);
  }
}
