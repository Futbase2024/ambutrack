import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../its/routes/its_routes.dart';
import '../../../responsable_farmacia/routes/responsable_farmacia_routes.dart';
import '../../../tramites/domain/repositories/ausencias_repository.dart';
import '../../../tramites/domain/repositories/tipos_ausencia_repository.dart';
import '../../../tramites/domain/repositories/vacaciones_repository.dart';
import '../widgets/incidencia/incidencia_detalle_sheet.dart';

/// Navega a la pantalla correspondiente según el tipo de notificación
void navegarSegunTipoNotificacion(BuildContext context, NotificacionEntity notificacion) {
  switch (notificacion.tipo) {
    case NotificacionTipo.trasladoAsignado:
    case NotificacionTipo.trasladoIniciado:
    case NotificacionTipo.trasladoFinalizado:
    case NotificacionTipo.trasladoCancelado:
    case NotificacionTipo.incidenciaTrasladoReportada:
    case NotificacionTipo.incidenciaTrasladoRespuesta:
    case NotificacionTipo.incidenciaTrasladoActualizada:
      // Navegar a la lista general de Mis Servicios
      debugPrint('📍 [Notificaciones] Navegando a Mis Servicios');
      context.go('/servicios');

    case NotificacionTipo.trasladoDesadjudicado:
      // No navegar porque el traslado ya no está asignado al usuario
      // Solo se marca como leída (ya se hizo antes de llamar a esta función)
      break;

    case NotificacionTipo.checklistPendiente:
      context.push('/checklist-ambulancia');

    case NotificacionTipo.vacacionSolicitada:
    case NotificacionTipo.vacacionAprobada:
    case NotificacionTipo.vacacionRechazada:
      _abrirVacacion(context, notificacion.entidadId);

    case NotificacionTipo.ausenciaSolicitada:
    case NotificacionTipo.ausenciaAprobada:
    case NotificacionTipo.ausenciaRechazada:
      _abrirAusencia(context, notificacion.entidadId);

    case NotificacionTipo.agendaPendiente:
      _mostrarMensaje(context, 'La agenda de pendientes la gestiona coordinación');

    case NotificacionTipo.cambioTurno:
      // Feature de turnos no implementado en mobile
      _mostrarMensaje(context, 'Los turnos los gestiona coordinación');

    case NotificacionTipo.incidenciaVehiculoReportada:
    case NotificacionTipo.incidenciaVehiculoActualizada:
    case NotificacionTipo.incidenciaVehiculoAsignada:
    case NotificacionTipo.incidenciaVehiculoCritica:
    case NotificacionTipo.incidenciaVehiculoSinAtender:
      showIncidenciaDetalleSheet(context, notificacion);

    case NotificacionTipo.ordenReparacionAsignada:
    case NotificacionTipo.ordenReparacionFinalizada:
    case NotificacionTipo.ordenReparacionEsperandoRepuestos:
    case NotificacionTipo.ordenReparacionReabierta:
      final String? ordenId = notificacion.entidadId;
      if (ordenId != null) {
        debugPrint('📍 [Notificaciones] Abriendo orden de reparación $ordenId');
        context.push('/taller/ordenes/$ordenId');
      }

    case NotificacionTipo.alertaCaducidad:
      debugPrint('📍 [Notificaciones] Navegando a Caducidades');
      context.push('/vehiculo/caducidades');

    case NotificacionTipo.inicioTurnoPendiente:
    case NotificacionTipo.inicioTurnoAprobado:
    case NotificacionTipo.inicioTurnoRechazado:
    case NotificacionTipo.salidaDeclaradaPendiente:
      context.push('/registro-horario');

    case NotificacionTipo.salidaDeclaradaAceptada:
    case NotificacionTipo.salidaDeclaradaRechazada:
      context.push('/mi-cuadrante');

    case NotificacionTipo.vestuarioSolicitado:
    case NotificacionTipo.vestuarioAprobado:
    case NotificacionTipo.vestuarioRechazado:
    case NotificacionTipo.vestuarioEntregado:
      context.push('/vestuario');

    case NotificacionTipo.reposicionSolicitada:
      context.go(rutaSolicitudesFarmacia);

    case NotificacionTipo.reposicionResuelta:
      context.push('/vehiculo/caducidades/solicitudes');

    case NotificacionTipo.alerta when notificacion.entidadTipo == entidadTipoIts:
      debugPrint('📍 [Notificaciones] Navegando a la lista de ITS');
      context.push(rutaItsPara(_roles(context)));

    case NotificacionTipo.alerta:
    case NotificacionTipo.info:
      // Solo marcar como leída, sin navegación adicional
      break;
  }
}

/// Roles del usuario autenticado (vacío sin sesión)
List<String> _roles(BuildContext context) {
  final AuthState auth = context.read<AuthBloc>().state;
  return auth is AuthAuthenticated ? auth.user.roles : const <String>[];
}

/// Abre el detalle de la vacación; si no se puede cargar, la lista de trámites
Future<void> _abrirVacacion(BuildContext context, String? id) async {
  if (id == null) {
    context.go('/tramites');
    return;
  }
  try {
    final VacacionesEntity vacacion = await getIt<VacacionesRepository>().getById(id);
    if (context.mounted) {
      debugPrint('📍 [Notificaciones] Abriendo vacación $id');
      await context.push('/tramites/vacacion/$id', extra: vacacion);
    }
  } catch (e) {
    debugPrint('⚠️ [Notificaciones] No se pudo cargar la vacación $id: $e');
    if (context.mounted) {
      context.go('/tramites');
    }
  }
}

/// Abre el detalle de la ausencia; si no se puede cargar, la lista de trámites
Future<void> _abrirAusencia(BuildContext context, String? id) async {
  if (id == null) {
    context.go('/tramites');
    return;
  }
  try {
    final AusenciaEntity ausencia = await getIt<AusenciasRepository>().getById(id);
    final TipoAusenciaEntity tipo = await getIt<TiposAusenciaRepository>().getById(ausencia.idTipoAusencia);
    if (context.mounted) {
      debugPrint('📍 [Notificaciones] Abriendo ausencia $id');
      await context.push('/tramites/ausencia/$id', extra: <String, dynamic>{'ausencia': ausencia, 'tipo': tipo});
    }
  } catch (e) {
    debugPrint('⚠️ [Notificaciones] No se pudo cargar la ausencia $id: $e');
    if (context.mounted) {
      context.go('/tramites');
    }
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
