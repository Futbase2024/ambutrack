import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Prioridad de los mensajes que tráfico envía al conductor desde la web
enum PrioridadMensajeTrafico {
  normal(Icons.chat_bubble_rounded, AppColors.primary),
  importante(Icons.priority_high_rounded, AppColors.warning),
  urgente(Icons.warning_amber_rounded, AppColors.emergency);

  const PrioridadMensajeTrafico(this.icono, this.color);

  final IconData icono;
  final Color color;

  /// Prioridad del mensaje de tráfico; null si la notificación no lo es.
  ///
  /// Usa `metadata.prioridad`; los mensajes anteriores a ese campo se deducen
  /// del título que pone la web ("URGENTE · Tráfico", "Aviso importante…").
  static PrioridadMensajeTrafico? de(NotificacionEntity notificacion) {
    final Map<String, dynamic> metadata = notificacion.metadata;
    if (metadata['origen'] != 'planificacion_trafico') return null;
    final Object? valor = metadata['prioridad'];
    for (final PrioridadMensajeTrafico p in values) {
      if (p.name == valor) return p;
    }
    final String titulo = notificacion.titulo.toLowerCase();
    if (titulo.contains('urgente')) return urgente;
    if (titulo.contains('importante')) return importante;
    return normal;
  }
}

/// Icono y color de una notificación concreta: los mensajes de tráfico según
/// su prioridad; el resto según su tipo
(IconData, Color) iconoYColorDeNotificacion(NotificacionEntity notificacion) {
  final PrioridadMensajeTrafico? prioridad = PrioridadMensajeTrafico.de(notificacion);
  if (prioridad != null) return (prioridad.icono, prioridad.color);
  return iconoYColorNotificacion(notificacion.tipo);
}

/// Icono y color (AppColors) asociados a cada tipo de notificación
(IconData, Color) iconoYColorNotificacion(NotificacionTipo tipo) {
  switch (tipo) {
    case NotificacionTipo.alerta:
      return (Icons.warning_rounded, AppColors.error);
    case NotificacionTipo.trasladoAsignado:
      return (Icons.local_hospital_rounded, AppColors.primary);
    case NotificacionTipo.trasladoDesadjudicado:
      return (Icons.cancel_rounded, AppColors.warning);
    case NotificacionTipo.trasladoIniciado:
      return (Icons.play_circle_rounded, AppColors.success);
    case NotificacionTipo.trasladoFinalizado:
      return (Icons.check_circle_rounded, AppColors.secondaryDark);
    case NotificacionTipo.trasladoCancelado:
      return (Icons.cancel_rounded, AppColors.error);
    case NotificacionTipo.checklistPendiente:
      return (Icons.checklist_rounded, AppColors.warning);
    case NotificacionTipo.incidenciaTrasladoReportada:
      return (Icons.warning_amber_rounded, AppColors.warning);
    case NotificacionTipo.incidenciaTrasladoRespuesta:
    case NotificacionTipo.incidenciaTrasladoActualizada:
      return (Icons.support_agent_rounded, AppColors.primary);
    case NotificacionTipo.vacacionSolicitada:
    case NotificacionTipo.ausenciaSolicitada:
      return (Icons.event_rounded, AppColors.info);
    case NotificacionTipo.vacacionAprobada:
    case NotificacionTipo.ausenciaAprobada:
      return (Icons.check_circle_rounded, AppColors.success);
    case NotificacionTipo.vacacionRechazada:
    case NotificacionTipo.ausenciaRechazada:
      return (Icons.cancel_rounded, AppColors.error);
    case NotificacionTipo.cambioTurno:
      return (Icons.swap_horiz_rounded, AppColors.primaryDark);
    case NotificacionTipo.incidenciaVehiculoReportada:
      return (Icons.build_circle_rounded, AppColors.warning);
    case NotificacionTipo.incidenciaVehiculoActualizada:
      return (Icons.handyman_rounded, AppColors.success);
    case NotificacionTipo.incidenciaVehiculoAsignada:
      return (Icons.assignment_ind_rounded, AppColors.info);
    case NotificacionTipo.incidenciaVehiculoCritica:
      return (Icons.no_crash_rounded, AppColors.emergency);
    case NotificacionTipo.incidenciaVehiculoSinAtender:
      return (Icons.alarm_rounded, AppColors.warning);
    case NotificacionTipo.ordenReparacionAsignada:
      return (Icons.car_repair_rounded, AppColors.info);
    case NotificacionTipo.ordenReparacionFinalizada:
      return (Icons.task_alt_rounded, AppColors.success);
    case NotificacionTipo.ordenReparacionEsperandoRepuestos:
      return (Icons.inventory_2_rounded, AppColors.warning);
    case NotificacionTipo.ordenReparacionReabierta:
      return (Icons.replay_rounded, AppColors.warning);
    case NotificacionTipo.alertaCaducidad:
      return (Icons.warning_amber_rounded, AppColors.warning);
    case NotificacionTipo.agendaPendiente:
      return (Icons.event_note_rounded, AppColors.primary);
    case NotificacionTipo.inicioTurnoPendiente:
    case NotificacionTipo.salidaDeclaradaPendiente:
      return (Icons.pending_actions_rounded, AppColors.warning);
    case NotificacionTipo.inicioTurnoAprobado:
    case NotificacionTipo.salidaDeclaradaAceptada:
    case NotificacionTipo.vestuarioAprobado:
    case NotificacionTipo.vestuarioEntregado:
      return (Icons.check_circle_rounded, AppColors.success);
    case NotificacionTipo.inicioTurnoRechazado:
    case NotificacionTipo.salidaDeclaradaRechazada:
    case NotificacionTipo.vestuarioRechazado:
      return (Icons.cancel_rounded, AppColors.error);
    case NotificacionTipo.vestuarioSolicitado:
      return (Icons.checkroom_rounded, AppColors.primary);
    case NotificacionTipo.reposicionSolicitada:
      return (Icons.inventory_2_rounded, AppColors.warning);
    case NotificacionTipo.reposicionResuelta:
      return (Icons.inventory_rounded, AppColors.primary);
    case NotificacionTipo.info:
      return (Icons.info_rounded, AppColors.primary);
  }
}
