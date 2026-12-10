import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import '../../../../core/widgets/badges/app_badge_estado.dart';

/// Indicativo + matrícula: "A-12 · 1234ABC" (o solo la matrícula)
String etiquetaVehiculo(VehiculoEntity v) {
  final String? indicativo = (v.alias?.trim().isNotEmpty ?? false) ? v.alias : v.numeroInterno;
  final String matricula = v.matricula.toUpperCase();
  return (indicativo == null || indicativo.trim().isEmpty) ? matricula : '${indicativo.trim()} · $matricula';
}

/// Badge del estado operativo del vehículo
AppBadgeEstilo estiloEstadoVehiculo(VehiculoEstado estado) {
  return switch (estado) {
    VehiculoEstado.activo => AppBadgeEstilo.ok('Operativo'),
    VehiculoEstado.mantenimiento => AppBadgeEstilo.aviso('Mantenimiento'),
    VehiculoEstado.reparacion => AppBadgeEstilo.aviso('En taller'),
    VehiculoEstado.baja => AppBadgeEstilo.error('Baja'),
  };
}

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

/// "hace 5 min", "hace 3 h", "hace 2 d"
String antiguedad(DateTime fecha, {DateTime? ahora}) {
  final Duration d = (ahora ?? DateTime.now()).difference(fecha.toLocal());
  if (d.inMinutes < 60) {
    return 'hace ${d.inMinutes.clamp(0, 59)} min';
  }
  if (d.inHours < 24) {
    return 'hace ${d.inHours} h';
  }
  return 'hace ${d.inDays} d';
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
