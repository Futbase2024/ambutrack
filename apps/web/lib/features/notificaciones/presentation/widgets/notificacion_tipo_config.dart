import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Configuración visual para cada tipo de notificación
class NotificacionTipoConfig {
  const NotificacionTipoConfig({
    required this.icon,
    required this.color,
    required this.label,
    this.routeName,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String? routeName;
}

/// Devuelve la configuración visual para un tipo de notificación
NotificacionTipoConfig getNotificacionTipoConfig(NotificacionTipo tipo) {
  switch (tipo) {
    case NotificacionTipo.inicioTurnoPendiente:
      return const NotificacionTipoConfig(
        icon: Icons.pending_actions_outlined,
        color: AppColors.warning,
        label: 'Inicio de Turno Fuera de Base',
        routeName: 'personal_inicios_turno',
      );
    case NotificacionTipo.salidaDeclaradaPendiente:
      return const NotificacionTipoConfig(
        icon: Icons.timer_outlined,
        color: AppColors.warning,
        label: 'Salida Declarada por Revisar',
        routeName: 'personal_inicios_turno',
      );
    case NotificacionTipo.salidaDeclaradaAceptada:
      return const NotificacionTipoConfig(
        icon: Icons.task_alt,
        color: AppColors.success,
        label: 'Salida Declarada Aceptada',
      );
    case NotificacionTipo.salidaDeclaradaRechazada:
      return const NotificacionTipoConfig(
        icon: Icons.timer_off_outlined,
        color: AppColors.error,
        label: 'Salida Declarada Rechazada',
      );
    case NotificacionTipo.inicioTurnoAprobado:
      return const NotificacionTipoConfig(
        icon: Icons.check_circle_outline,
        color: AppColors.success,
        label: 'Inicio de Turno Validado',
      );
    case NotificacionTipo.inicioTurnoRechazado:
      return const NotificacionTipoConfig(
        icon: Icons.cancel_outlined,
        color: AppColors.error,
        label: 'Inicio de Turno Rechazado',
      );
    case NotificacionTipo.vestuarioSolicitado:
      return const NotificacionTipoConfig(
        icon: Icons.checkroom_outlined,
        color: AppColors.info,
        label: 'Solicitud de Vestuario',
        routeName: 'personal_solicitudes_vestuario',
      );
    case NotificacionTipo.vestuarioAprobado:
    case NotificacionTipo.vestuarioEntregado:
      return const NotificacionTipoConfig(
        icon: Icons.check_circle_outline,
        color: AppColors.success,
        label: 'Vestuario',
      );
    case NotificacionTipo.vestuarioRechazado:
      return const NotificacionTipoConfig(
        icon: Icons.cancel_outlined,
        color: AppColors.error,
        label: 'Vestuario Rechazado',
      );
    case NotificacionTipo.reposicionSolicitada:
      return const NotificacionTipoConfig(
        icon: Icons.inventory_2_outlined,
        color: AppColors.warning,
        label: 'Solicitud de Reposición',
        routeName: 'almacen_solicitudes',
      );
    case NotificacionTipo.reposicionResuelta:
      return const NotificacionTipoConfig(
        icon: Icons.inventory_outlined,
        color: AppColors.info,
        label: 'Reposición Resuelta',
      );
    case NotificacionTipo.incidenciaVehiculoReportada:
      return const NotificacionTipoConfig(
        icon: Icons.car_crash_outlined,
        color: AppColors.error,
        label: 'Incidencia de Vehículo',
        routeName: 'flota_historial_averias',
      );
    case NotificacionTipo.incidenciaVehiculoActualizada:
      return const NotificacionTipoConfig(
        icon: Icons.handyman_outlined,
        color: AppColors.success,
        label: 'Incidencia Actualizada',
        routeName: 'flota_historial_averias',
      );
    case NotificacionTipo.incidenciaVehiculoAsignada:
      return const NotificacionTipoConfig(
        icon: Icons.assignment_ind_outlined,
        color: AppColors.info,
        label: 'Avería Asignada',
        routeName: 'flota_historial_averias',
      );
    case NotificacionTipo.incidenciaVehiculoCritica:
      return const NotificacionTipoConfig(
        icon: Icons.no_crash_outlined,
        color: AppColors.emergency,
        label: 'Vehículo Inmovilizado',
        routeName: 'flota_historial_averias',
      );
    case NotificacionTipo.incidenciaVehiculoSinAtender:
      return const NotificacionTipoConfig(
        icon: Icons.alarm_outlined,
        color: AppColors.warning,
        label: 'Avería sin Atender',
        routeName: 'flota_historial_averias',
      );
    case NotificacionTipo.ordenReparacionAsignada:
      return const NotificacionTipoConfig(
        icon: Icons.car_repair_outlined,
        color: AppColors.info,
        label: 'Orden Asignada',
        routeName: 'taller_ordenes_reparacion',
      );
    case NotificacionTipo.ordenReparacionFinalizada:
      return const NotificacionTipoConfig(
        icon: Icons.task_alt_outlined,
        color: AppColors.success,
        label: 'Orden Finalizada',
        routeName: 'taller_ordenes_reparacion',
      );
    case NotificacionTipo.ordenReparacionEsperandoRepuestos:
      return const NotificacionTipoConfig(
        icon: Icons.inventory_2_outlined,
        color: AppColors.warning,
        label: 'Esperando Repuestos',
        routeName: 'taller_ordenes_reparacion',
      );
    case NotificacionTipo.ordenReparacionReabierta:
      return const NotificacionTipoConfig(
        icon: Icons.replay_outlined,
        color: AppColors.warning,
        label: 'Orden Reabierta',
        routeName: 'taller_ordenes_reparacion',
      );
    case NotificacionTipo.ausenciaSolicitada:
      return const NotificacionTipoConfig(
        icon: Icons.calendar_today_outlined,
        color: AppColors.info,
        label: 'Ausencia Solicitada',
        routeName: 'personal_ausencias',
      );
    case NotificacionTipo.ausenciaAprobada:
      return const NotificacionTipoConfig(
        icon: Icons.check_circle_outline,
        color: AppColors.success,
        label: 'Ausencia Aprobada',
        routeName: 'personal_ausencias',
      );
    case NotificacionTipo.ausenciaRechazada:
      return const NotificacionTipoConfig(
        icon: Icons.cancel_outlined,
        color: AppColors.error,
        label: 'Ausencia Rechazada',
        routeName: 'personal_ausencias',
      );
    case NotificacionTipo.vacacionSolicitada:
      return const NotificacionTipoConfig(
        icon: Icons.calendar_today_outlined,
        color: AppColors.info,
        label: 'Vacaciones Solicitadas',
        routeName: 'personal_vacaciones',
      );
    case NotificacionTipo.vacacionAprobada:
      return const NotificacionTipoConfig(
        icon: Icons.check_circle_outline,
        color: AppColors.success,
        label: 'Vacaciones Aprobadas',
        routeName: 'personal_vacaciones',
      );
    case NotificacionTipo.vacacionRechazada:
      return const NotificacionTipoConfig(
        icon: Icons.cancel_outlined,
        color: AppColors.error,
        label: 'Vacaciones Rechazadas',
        routeName: 'personal_vacaciones',
      );
    case NotificacionTipo.cambioTurno:
      return const NotificacionTipoConfig(
        icon: Icons.swap_horiz_outlined,
        color: AppColors.success,
        label: 'Cambio de Turno',
        routeName: 'servicios_planificar',
      );
    case NotificacionTipo.trasladoAsignado:
      return const NotificacionTipoConfig(
        icon: Icons.local_shipping_outlined,
        color: AppColors.success,
        label: 'Traslado Asignado',
      );
    case NotificacionTipo.trasladoDesadjudicado:
      return const NotificacionTipoConfig(
        icon: Icons.remove_circle_outline,
        color: AppColors.warning,
        label: 'Traslado Desasignado',
      );
    case NotificacionTipo.trasladoIniciado:
      return const NotificacionTipoConfig(
        icon: Icons.play_arrow_outlined,
        color: AppColors.success,
        label: 'Traslado Iniciado',
      );
    case NotificacionTipo.trasladoFinalizado:
      return const NotificacionTipoConfig(
        icon: Icons.done_all_outlined,
        color: AppColors.success,
        label: 'Traslado Finalizado',
      );
    case NotificacionTipo.trasladoCancelado:
      return const NotificacionTipoConfig(
        icon: Icons.block_outlined,
        color: AppColors.warning,
        label: 'Traslado Cancelado',
      );
    case NotificacionTipo.incidenciaTrasladoReportada:
      return const NotificacionTipoConfig(
        icon: Icons.warning_amber_rounded,
        color: AppColors.warning,
        label: 'Incidencia en Servicio',
        routeName: 'servicios_incidencias',
      );
    case NotificacionTipo.incidenciaTrasladoRespuesta:
    case NotificacionTipo.incidenciaTrasladoActualizada:
      return const NotificacionTipoConfig(
        icon: Icons.support_agent,
        color: AppColors.info,
        label: 'Incidencia Actualizada',
        routeName: 'servicios_incidencias',
      );
    case NotificacionTipo.checklistPendiente:
      return const NotificacionTipoConfig(
        icon: Icons.checklist_outlined,
        color: AppColors.warning,
        label: 'Checklist Pendiente',
      );
    case NotificacionTipo.alerta:
      return const NotificacionTipoConfig(
        icon: Icons.warning_amber_outlined,
        color: AppColors.emergency,
        label: 'Alerta',
      );
    case NotificacionTipo.alertaCaducidad:
      return const NotificacionTipoConfig(
        icon: Icons.event_busy_outlined,
        color: AppColors.warning,
        label: 'Alerta de Caducidad',
      );
    case NotificacionTipo.agendaPendiente:
      return const NotificacionTipoConfig(
        icon: Icons.event_note_outlined,
        color: AppColors.info,
        label: 'Pendiente Programado',
        routeName: 'servicios_agenda_pendientes',
      );
    case NotificacionTipo.info:
      return const NotificacionTipoConfig(
        icon: Icons.info_outlined,
        color: AppColors.info,
        label: 'Información',
      );
  }
}
