import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import '../../../../core/widgets/badges/app_badge_estado.dart';

/// Badge de prioridad de una incidencia
AppBadgeEstilo estiloPrioridad(PrioridadIncidencia prioridad) {
  return switch (prioridad) {
    PrioridadIncidencia.critica || PrioridadIncidencia.alta => AppBadgeEstilo.error(prioridad.nombre),
    PrioridadIncidencia.media => AppBadgeEstilo.aviso(prioridad.nombre),
    PrioridadIncidencia.baja => AppBadgeEstilo.neutro(prioridad.nombre),
  };
}

/// Badge del estado de una incidencia
AppBadgeEstilo estiloEstadoIncidencia(EstadoIncidencia estado) {
  return switch (estado) {
    EstadoIncidencia.reportada => AppBadgeEstilo.aviso(estado.nombre),
    EstadoIncidencia.enRevision || EstadoIncidencia.enReparacion => AppBadgeEstilo.neutro(estado.nombre),
    EstadoIncidencia.resuelta || EstadoIncidencia.cerrada => AppBadgeEstilo.ok(estado.nombre),
  };
}

/// Pestañas de la lista de incidencias
enum SegmentoIncidencias {
  abiertas('Abiertas', <EstadoIncidencia>{EstadoIncidencia.reportada, EstadoIncidencia.enRevision}),
  enTaller('En taller', <EstadoIncidencia>{EstadoIncidencia.enReparacion}),
  resueltas('Resueltas', <EstadoIncidencia>{EstadoIncidencia.resuelta, EstadoIncidencia.cerrada});

  const SegmentoIncidencias(this.etiqueta, this.estados);

  final String etiqueta;
  final Set<EstadoIncidencia> estados;
}

/// Incidencia sin resolver (cuenta como abierta en indicadores)
bool incidenciaAbierta(IncidenciaVehiculoEntity i) =>
    i.estado != EstadoIncidencia.resuelta && i.estado != EstadoIncidencia.cerrada;

/// Estados que cierran la incidencia (no los puede poner quien la reportó)
bool estadoCierra(EstadoIncidencia e) => e == EstadoIncidencia.resuelta || e == EstadoIncidencia.cerrada;
