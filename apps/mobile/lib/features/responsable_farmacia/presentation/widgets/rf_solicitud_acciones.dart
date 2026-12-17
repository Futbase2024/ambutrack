import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_motivo_dialog.dart';
import '../cubit/rf_solicitudes_cubit.dart';
import '../utils/rf_grupo_solicitud.dart';

/// Pide el motivo y rechaza las líneas abiertas del grupo (libera lo reservado)
Future<void> rechazarGrupoSolicitud(BuildContext context, RfGrupoSolicitud grupo) async {
  final RfSolicitudesCubit cubit = context.read<RfSolicitudesCubit>();
  final String? motivo = await pedirMotivoJefatura(
    context,
    titulo: 'Rechazar solicitud',
    mensaje: '${grupo.solicitante} recibirá el motivo del rechazo.',
    confirmar: 'Rechazar',
  );
  if (motivo == null) {
    return;
  }
  final String? error = await cubit.rechazar(grupo, motivo);
  if (!context.mounted) {
    return;
  }
  await showProfessionalResultDialog(
    context,
    title: error == null ? 'Solicitud rechazada' : 'No se ha podido rechazar',
    message: error ?? 'Se ha avisado al solicitante.',
    icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
    iconColor: error == null ? AppColors.success : AppColors.error,
  );
}

/// Confirma la entrega de lo preparado: el stock reservado pasa al vehículo
Future<void> entregarGrupoSolicitud(BuildContext context, RfGrupoSolicitud grupo) async {
  final RfSolicitudesCubit cubit = context.read<RfSolicitudesCubit>();
  final bool? ok = await showProfessionalConfirmDialog(
    context,
    title: 'Confirmar entrega',
    message: 'Se descontará del almacén y se asignará a ${grupo.vehiculo}:\n${grupo.resumen}.',
    confirmLabel: 'Entregar',
    icon: Icons.local_shipping_outlined,
    iconColor: AppColors.success,
  );
  if (ok != true) {
    return;
  }
  final String? error = await cubit.entregar(grupo);
  if (!context.mounted) {
    return;
  }
  await showProfessionalResultDialog(
    context,
    title: error == null ? 'Reposición confirmada' : 'No se ha podido entregar',
    message: error ?? 'El lote y las unidades han quedado descontados del almacén y asignados al vehículo.',
    icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
    iconColor: error == null ? AppColors.success : AppColors.error,
  );
}
