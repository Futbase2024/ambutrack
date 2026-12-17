import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

import '../utils/rf_grupo_solicitud.dart';

/// Pestañas de la bandeja de solicitudes
enum RfPestanaSolicitudes {
  pendientes('Pendientes'),
  preparadas('Preparadas'),
  entregadas('Entregadas');

  const RfPestanaSolicitudes(this.etiqueta);

  final String etiqueta;
}

class RfSolicitudesState extends Equatable {
  const RfSolicitudesState({
    this.cargando = true,
    this.solicitudes = const <SolicitudReposicionEntity>[],
    this.disponible = const <String, int>{},
    this.bajoMinimo = const <String>{},
    this.pestana = RfPestanaSolicitudes.pendientes,
    this.procesando = false,
    this.error,
  });

  final bool cargando;

  /// Abiertas (pendientes y preparadas) y las últimas entregadas
  final List<SolicitudReposicionEntity> solicitudes;

  /// Unidades libres en el almacén por producto (lotes vigentes)
  final Map<String, int> disponible;

  /// Productos con algún lote del almacén por debajo de su mínimo
  final Set<String> bajoMinimo;
  final RfPestanaSolicitudes pestana;
  final bool procesando;
  final String? error;

  List<SolicitudReposicionEntity> get pendientes =>
      solicitudes.where((SolicitudReposicionEntity s) => s.pendiente).toList();

  /// Grupos de una pestaña: abiertas las más antiguas primero, entregadas las más recientes primero
  List<RfGrupoSolicitud> grupos(RfPestanaSolicitudes p) {
    final List<SolicitudReposicionEntity> filtradas = solicitudes.where((SolicitudReposicionEntity s) {
      return switch (p) {
        RfPestanaSolicitudes.pendientes => s.pendiente,
        RfPestanaSolicitudes.preparadas => s.preparada,
        RfPestanaSolicitudes.entregadas => s.estado == EstadoSolicitudReposicion.servida,
      };
    }).toList();
    final List<RfGrupoSolicitud> g = RfGrupoSolicitud.agrupar(filtradas);
    if (p == RfPestanaSolicitudes.entregadas) {
      return g
        ..sort((RfGrupoSolicitud a, RfGrupoSolicitud b) => (b.resuelta ?? b.creada).compareTo(a.resuelta ?? a.creada));
    }
    return g..sort((RfGrupoSolicitud a, RfGrupoSolicitud b) => a.creada.compareTo(b.creada));
  }

  /// ¿Hay en el almacén lo que pide el grupo?
  RfDisponibilidad disponibilidad(RfGrupoSolicitud g) {
    RfDisponibilidad r = RfDisponibilidad.ok;
    for (final SolicitudReposicionEntity s in g.lineas) {
      final int libre = disponible[s.productoId] ?? 0;
      if (libre <= 0) {
        return RfDisponibilidad.sinStock;
      }
      if (libre < s.cantidad || bajoMinimo.contains(s.productoId)) {
        r = RfDisponibilidad.bajo;
      }
    }
    return r;
  }

  RfSolicitudesState copyWith({
    bool? cargando,
    List<SolicitudReposicionEntity>? solicitudes,
    Map<String, int>? disponible,
    Set<String>? bajoMinimo,
    RfPestanaSolicitudes? pestana,
    bool? procesando,
    String? error,
  }) => RfSolicitudesState(
    cargando: cargando ?? this.cargando,
    solicitudes: solicitudes ?? this.solicitudes,
    disponible: disponible ?? this.disponible,
    bajoMinimo: bajoMinimo ?? this.bajoMinimo,
    pestana: pestana ?? this.pestana,
    procesando: procesando ?? this.procesando,
    error: error,
  );

  @override
  List<Object?> get props => <Object?>[cargando, solicitudes, disponible, bajoMinimo, pestana, procesando, error];
}
