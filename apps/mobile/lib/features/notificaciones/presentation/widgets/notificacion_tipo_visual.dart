import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Icono y color (AppColors) asociados a cada tipo de notificación
(IconData, Color) iconoYColorNotificacion(NotificacionTipo tipo) {
  switch (tipo) {
    case NotificacionTipo.alerta:
      return (Icons.warning_rounded, AppColors.error);
    case NotificacionTipo.trasladoAsignado:
      return (Icons.local_shipping_rounded, AppColors.primary);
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
    case NotificacionTipo.alertaCaducidad:
      return (Icons.warning_amber_rounded, AppColors.warning);
    case NotificacionTipo.agendaPendiente:
      return (Icons.event_note_rounded, AppColors.primary);
    case NotificacionTipo.inicioTurnoPendiente:
      return (Icons.pending_actions_rounded, AppColors.warning);
    case NotificacionTipo.inicioTurnoAprobado:
    case NotificacionTipo.vestuarioAprobado:
    case NotificacionTipo.vestuarioEntregado:
      return (Icons.check_circle_rounded, AppColors.success);
    case NotificacionTipo.inicioTurnoRechazado:
    case NotificacionTipo.vestuarioRechazado:
      return (Icons.cancel_rounded, AppColors.error);
    case NotificacionTipo.vestuarioSolicitado:
      return (Icons.checkroom_rounded, AppColors.primary);
    case NotificacionTipo.info:
      return (Icons.info_rounded, AppColors.primary);
  }
}
