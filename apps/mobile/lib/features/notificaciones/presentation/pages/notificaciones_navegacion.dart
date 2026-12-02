import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../widgets/incidencia/incidencia_detalle_sheet.dart';

/// Navega a la pantalla correspondiente según el tipo de notificación
void navegarSegunTipoNotificacion(BuildContext context, NotificacionEntity notificacion) {
  switch (notificacion.tipo) {
    case NotificacionTipo.trasladoAsignado:
    case NotificacionTipo.trasladoIniciado:
    case NotificacionTipo.trasladoFinalizado:
    case NotificacionTipo.trasladoCancelado:
      // Navegar a la lista general de Mis Servicios
      debugPrint('📍 [Notificaciones] Navegando a Mis Servicios');
      context.push('/servicios');

    case NotificacionTipo.trasladoDesadjudicado:
      // No navegar porque el traslado ya no está asignado al usuario
      // Solo se marca como leída (ya se hizo antes de llamar a esta función)
      break;

    case NotificacionTipo.checklistPendiente:
      context.push('/checklist-ambulancia');

    case NotificacionTipo.vacacionSolicitada:
    case NotificacionTipo.vacacionAprobada:
    case NotificacionTipo.vacacionRechazada:
      // Feature de vacaciones no implementado en mobile
      _mostrarMensaje(context, 'Las vacaciones se gestionan desde la aplicación web');

    case NotificacionTipo.ausenciaSolicitada:
    case NotificacionTipo.ausenciaAprobada:
    case NotificacionTipo.ausenciaRechazada:
      // Feature de ausencias no implementado en mobile
      _mostrarMensaje(context, 'Las ausencias se gestionan desde la aplicación web');

    case NotificacionTipo.agendaPendiente:
      _mostrarMensaje(context, 'La agenda de pendientes se gestiona desde la aplicación web');

    case NotificacionTipo.cambioTurno:
      // Feature de turnos no implementado en mobile
      _mostrarMensaje(context, 'Los turnos se gestionan desde la aplicación web');

    case NotificacionTipo.incidenciaVehiculoReportada:
    case NotificacionTipo.incidenciaVehiculoActualizada:
      showIncidenciaDetalleSheet(context, notificacion);

    case NotificacionTipo.alertaCaducidad:
      debugPrint('📍 [Notificaciones] Navegando a Caducidades');
      context.push('/vehiculo/caducidades');

    case NotificacionTipo.inicioTurnoPendiente:
    case NotificacionTipo.inicioTurnoAprobado:
    case NotificacionTipo.inicioTurnoRechazado:
      context.push('/registro-horario');

    case NotificacionTipo.vestuarioSolicitado:
    case NotificacionTipo.vestuarioAprobado:
    case NotificacionTipo.vestuarioRechazado:
    case NotificacionTipo.vestuarioEntregado:
      context.push('/vestuario');

    case NotificacionTipo.alerta:
    case NotificacionTipo.info:
      // Solo marcar como leída, sin navegación adicional
      break;
  }
}

Future<void> _mostrarMensaje(BuildContext context, String mensaje) async {
  await showProfessionalResultDialog(
    context,
    title: 'Información',
    message: mensaje,
    icon: Icons.info_outline,
    iconColor: AppColors.info,
  );
}
