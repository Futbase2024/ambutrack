import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/ausencias_bloc.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/ausencias_event.dart';
import 'package:ambutrack_web/features/ausencias/presentation/widgets/form/solicitud_gestion_utils.dart';
import 'package:ambutrack_web/features/ausencias/presentation/widgets/gestionar_ausencia_dialog.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/models/plan_franja.dart';
import 'package:ambutrack_web/features/vacaciones/presentation/bloc/vacaciones_bloc.dart';
import 'package:ambutrack_web/features/vacaciones/presentation/bloc/vacaciones_event.dart';
import 'package:ambutrack_web/features/vacaciones/presentation/widgets/gestionar_vacacion_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Abre el diálogo de gestión completo (aprobar, rechazar, eliminar días…)
Future<void> planAbrirGestion(BuildContext context, PlanFranja franja, String nombre) {
  final VacacionesEntity? v = franja.vacacion;
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => v != null
        ? BlocProvider<VacacionesBloc>.value(
            value: context.read<VacacionesBloc>(),
            child: GestionarVacacionDialog(vacacion: v, nombrePersonal: nombre),
          )
        : BlocProvider<AusenciasBloc>.value(
            value: context.read<AusenciasBloc>(),
            child: GestionarAusenciaDialog(ausencia: franja.ausencia!, nombrePersonal: nombre),
          ),
  );
}

/// Aprueba ([aprobar] = true) o rechaza la solicitud pendiente tras confirmarlo
Future<void> planResolverSolicitud(
  BuildContext context, {
  required PlanFranja franja,
  required String nombre,
  required bool aprobar,
}) async {
  final String accion = aprobar ? 'Aprobar' : 'Rechazar';
  final Color color = aprobar ? AppColors.success : AppColors.error;
  final bool? ok = await showSimpleConfirmationDialog(
    context: context,
    title: '$accion solicitud',
    message: '${franja.etiqueta} de $nombre\n'
        '${SolicitudGestionUtils.periodo(franja.inicio, franja.fin)} (${franja.dias} días)\n\n'
        '¿Confirmas que quieres ${accion.toLowerCase()} esta solicitud?',
    confirmText: accion,
    icon: aprobar ? Icons.check_circle_outline : Icons.cancel_outlined,
    iconColor: color,
    confirmButtonColor: color,
  );
  if (ok != true || !context.mounted) {
    return;
  }
  try {
    final PersonalEntity aprobador = await SolicitudGestionUtils.obtenerPersonalAprobador();
    if (!context.mounted) {
      return;
    }
    _enviar(context, franja, aprobador.id, aprobar: aprobar);
    await showResultDialog(
      context: context,
      title: aprobar ? 'Solicitud aprobada' : 'Solicitud rechazada',
      message: '${franja.etiqueta} de $nombre ${aprobar ? 'aprobada' : 'rechazada'}.',
      type: aprobar ? ResultType.success : ResultType.warning,
    );
  } catch (e) {
    debugPrint('❌ Planificación: error al ${accion.toLowerCase()} ${franja.id} - $e');
    if (context.mounted) {
      await showResultDialog(
        context: context,
        title: 'No se pudo ${accion.toLowerCase()}',
        message: 'La solicitud no se ha modificado.',
        details: e.toString(),
        type: ResultType.error,
      );
    }
  }
}

void _enviar(BuildContext context, PlanFranja franja, String aprobadorId, {required bool aprobar}) {
  final VacacionesEntity? v = franja.vacacion;
  if (v != null) {
    context.read<VacacionesBloc>().add(
          VacacionesUpdateRequested(
            v.copyWith(
              estado: aprobar ? 'aprobada' : 'rechazada',
              aprobadoPor: aprobadorId,
              fechaAprobacion: DateTime.now(),
            ),
          ),
        );
    return;
  }
  final String id = franja.ausencia!.id;
  context.read<AusenciasBloc>().add(
        aprobar
            ? AusenciaAprobarRequested(idAusencia: id, aprobadoPor: aprobadorId)
            : AusenciaRechazarRequested(idAusencia: id, aprobadoPor: aprobadorId),
      );
}
