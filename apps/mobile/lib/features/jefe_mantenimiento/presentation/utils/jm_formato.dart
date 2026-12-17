import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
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

/// Color de acento de una prioridad de incidencia
Color colorPrioridad(PrioridadIncidencia prioridad) {
  return switch (prioridad) {
    PrioridadIncidencia.critica => AppColors.emergency,
    PrioridadIncidencia.alta => AppColors.highPriority,
    PrioridadIncidencia.media => AppColors.mediumPriority,
    PrioridadIncidencia.baja => AppColors.inactive,
  };
}

/// Color de acento del estado de una incidencia (para las ya no abiertas)
Color colorEstadoIncidencia(EstadoIncidencia estado) {
  return switch (estado) {
    EstadoIncidencia.reportada => AppColors.warning,
    EstadoIncidencia.enRevision || EstadoIncidencia.enReparacion => AppColors.info,
    EstadoIncidencia.resuelta || EstadoIncidencia.cerrada => AppColors.success,
  };
}

/// Color del estado operativo de un vehículo
Color colorEstadoVehiculo(VehiculoEstado estado) {
  return switch (estado) {
    VehiculoEstado.activo => AppColors.success,
    VehiculoEstado.mantenimiento || VehiculoEstado.reparacion => AppColors.warning,
    VehiculoEstado.baja => AppColors.error,
  };
}

/// Icono de un tipo de vencimiento/alerta de mantenimiento
IconData iconoAlerta(TipoAlertaMantenimiento tipo) {
  return switch (tipo) {
    TipoAlertaMantenimiento.itv => Icons.fact_check_outlined,
    TipoAlertaMantenimiento.seguro => Icons.shield_outlined,
    TipoAlertaMantenimiento.homologacion => Icons.verified_outlined,
    TipoAlertaMantenimiento.mantenimientoVehiculo ||
    TipoAlertaMantenimiento.mantenimientoProgramado => Icons.build_outlined,
    TipoAlertaMantenimiento.ordenAbierta => Icons.car_repair_outlined,
    TipoAlertaMantenimiento.repuestoPendiente => Icons.inventory_2_outlined,
  };
}

/// Iniciales de un nombre ("JUAN PÉREZ" → "JP")
String iniciales(String nombre) {
  final List<String> partes = nombre.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
  if (partes.isEmpty) {
    return '?';
  }
  final String a = partes.first[0];
  final String b = partes.length > 1 ? partes[1][0] : '';
  return '$a$b'.toUpperCase();
}

/// Color de urgencia de un vencimiento: rojo vencido, ámbar ≤7 días, azul el resto
Color colorVencimiento(AlertaMantenimientoEntity alerta) {
  if (alerta.dias < 0) {
    return AppColors.error;
  }
  return alerta.dias <= 7 ? AppColors.warning : AppColors.info;
}

/// Color de urgencia de un plazo en el Inicio (Stitch): rojo ≤7 días o vencido, ámbar ≤15, azul el resto
Color colorUrgenciaPlazo(int dias) {
  if (dias <= 7) {
    return AppColors.emergency;
  }
  return dias <= 15 ? AppColors.warning : AppColors.primary;
}

/// "6 días", "Hoy", "Vencido hace 3 días"
String textoPlazo(int dias) {
  if (dias == 0) {
    return 'Hoy';
  }
  final int n = dias.abs();
  final String txt = '$n ${n == 1 ? 'día' : 'días'}';
  return dias < 0 ? 'Vencido hace $txt' : txt;
}

/// Icono de la fila de una incidencia según su tipo
IconData iconoTipoIncidencia(TipoIncidencia tipo) {
  return switch (tipo) {
    TipoIncidencia.mecanica => Icons.warning_amber_rounded,
    TipoIncidencia.electrica => Icons.bolt_rounded,
    TipoIncidencia.carroceria => Icons.directions_car_outlined,
    TipoIncidencia.neumaticos => Icons.tire_repair_outlined,
    TipoIncidencia.limpieza => Icons.cleaning_services_outlined,
    TipoIncidencia.equipamiento => Icons.medical_services_outlined,
    TipoIncidencia.documentacion => Icons.description_outlined,
    TipoIncidencia.otra => Icons.build_outlined,
  };
}
