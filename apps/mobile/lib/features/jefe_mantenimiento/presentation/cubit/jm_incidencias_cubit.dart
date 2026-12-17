import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_incidencias_repository.dart';
import '../utils/jm_formato.dart';
import '../utils/jm_resumen_flota.dart';

class JmIncidenciasState extends Equatable {
  const JmIncidenciasState({
    this.carga = CargaJefatura.cargando,
    this.incidencias = const <JmIncidenciaConVehiculo>[],
    this.segmento = SegmentoIncidencias.abiertas,
    this.error,
  });

  final CargaJefatura carga;
  final List<JmIncidenciaConVehiculo> incidencias;
  final SegmentoIncidencias segmento;
  final String? error;

  /// Incidencias del segmento elegido (abiertas: más prioritarias primero)
  List<JmIncidenciaConVehiculo> get visibles {
    final List<JmIncidenciaConVehiculo> lista = incidencias
        .where((JmIncidenciaConVehiculo i) => segmento.estados.contains(i.incidencia.estado))
        .toList();
    if (segmento != SegmentoIncidencias.resueltas) {
      lista.sort((JmIncidenciaConVehiculo a, JmIncidenciaConVehiculo b) {
        final int p = b.incidencia.prioridad.index.compareTo(a.incidencia.prioridad.index);
        return p != 0 ? p : a.incidencia.fechaReporte.compareTo(b.incidencia.fechaReporte);
      });
    }
    return lista;
  }

  int contar(SegmentoIncidencias s) =>
      incidencias.where((JmIncidenciaConVehiculo i) => s.estados.contains(i.incidencia.estado)).length;

  JmIncidenciasState copyWith({
    CargaJefatura? carga,
    List<JmIncidenciaConVehiculo>? incidencias,
    SegmentoIncidencias? segmento,
    String? error,
  }) {
    return JmIncidenciasState(
      carga: carga ?? this.carga,
      incidencias: incidencias ?? this.incidencias,
      segmento: segmento ?? this.segmento,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, incidencias, segmento, error];
}

/// Lista de incidencias de vehículo por segmento (abiertas, en taller, resueltas)
class JmIncidenciasCubit extends Cubit<JmIncidenciasState> {
  JmIncidenciasCubit(this._incidencias, this._flota) : super(const JmIncidenciasState());

  final JmIncidenciasRepository _incidencias;
  final JmFlotaRepository _flota;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[_incidencias.getAll(), _flota.getVehiculos()]);
      final Map<String, String> etiquetas = etiquetasVehiculos(r[1] as List<VehiculoEntity>);
      final List<JmIncidenciaConVehiculo> lista = (r[0] as List<IncidenciaVehiculoEntity>)
          .map(
            (IncidenciaVehiculoEntity i) =>
                JmIncidenciaConVehiculo(incidencia: i, vehiculo: etiquetas[i.vehiculoId] ?? 'Vehículo'),
          )
          .toList();
      emit(state.copyWith(carga: CargaJefatura.listo, incidencias: lista));
    } catch (e) {
      debugPrint('❌ [JmIncidenciasCubit] Error al cargar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se han podido cargar las incidencias.'));
    }
  }

  void elegirSegmento(SegmentoIncidencias segmento) => emit(state.copyWith(segmento: segmento));

  /// URLs firmadas ya pedidas (miniaturas de la lista), por ruta en el bucket
  final Map<String, Future<String?>> _urls = <String, Future<String?>>{};

  /// URL de una foto para su miniatura (null si no está disponible)
  Future<String?> urlFoto(String ruta) {
    if (ruta.startsWith('http')) {
      return Future<String?>.value(ruta);
    }
    return _urls.putIfAbsent(ruta, () async {
      try {
        return await _incidencias.getUrlFoto(ruta);
      } catch (e) {
        debugPrint('⚠️ [JmIncidenciasCubit] Miniatura no disponible ($ruta): $e');
        return null;
      }
    });
  }
}
