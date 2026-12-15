import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/vestuario_cubit.dart';
import '../cubit/vestuario_state.dart';
import 'prenda_acciones_sheet.dart';
import 'solicitud_form_sheet.dart';

/// Toque en una prenda: hoja de acciones y, si elige una, formulario de solicitud
Future<void> abrirAccionesPrenda(BuildContext context, VestuarioEntity prenda) async {
  if (!prenda.activo) {
    return;
  }
  final bool enCurso = context.read<VestuarioCubit>().state.tieneSolicitudAbierta(prenda.id);
  final TipoSolicitudVestuario? tipo = await showPrendaAccionesSheet(context, prenda: prenda, enCurso: enCurso);
  if (tipo != null && context.mounted) {
    await solicitarVestuario(context, tipo: tipo, prenda: prenda);
  }
}

/// Abre el formulario y envía la solicitud. Sin [tipo]: reposición si tiene prendas, si no prenda nueva
Future<void> solicitarVestuario(BuildContext context, {TipoSolicitudVestuario? tipo, VestuarioEntity? prenda}) async {
  final VestuarioCubit cubit = context.read<VestuarioCubit>();
  final VestuarioState state = cubit.state;
  if (state.status != VestuarioStatus.listo) {
    return;
  }
  final TipoSolicitudVestuario tipoInicial =
      tipo ?? (state.prendasActivas.isEmpty ? TipoSolicitudVestuario.nueva : TipoSolicitudVestuario.reposicion);
  final NuevaSolicitudVestuario? datos =
      await showSolicitudFormSheet(context, state: state, tipo: tipoInicial, prendaActual: prenda);
  if (datos == null || !context.mounted) {
    return;
  }
  final String? error = await cubit.solicitar(datos);
  if (context.mounted) {
    await _resultado(
      context,
      error: error,
      exito: 'Solicitud enviada. Almacén la revisará y te avisaremos con una notificación.',
    );
  }
}

/// Confirma y cancela una solicitud pendiente
Future<void> cancelarSolicitudVestuario(BuildContext context, SolicitudVestuarioEntity solicitud) async {
  final VestuarioCubit cubit = context.read<VestuarioCubit>();
  final bool? ok = await showProfessionalConfirmDialog(
    context,
    title: '¿Cancelar solicitud?',
    message: 'Se cancelará tu solicitud de ${solicitud.prenda}.',
    confirmLabel: 'Cancelar solicitud',
    cancelLabel: 'Volver',
    icon: Icons.warning_amber_rounded,
    iconColor: AppColors.warning,
  );
  if (!(ok ?? false) || !context.mounted) {
    return;
  }
  final String? error = await cubit.cancelar(solicitud.id);
  if (context.mounted) {
    await _resultado(context, error: error, exito: 'Solicitud cancelada.');
  }
}

/// Guarda las tallas del trabajador
Future<void> guardarTallasVestuario(BuildContext context, TallasPersonalEntity tallas) async {
  final String? error = await context.read<VestuarioCubit>().guardarTallas(tallas);
  if (context.mounted) {
    await _resultado(context, error: error, exito: 'Tus tallas se han guardado.');
  }
}

Future<void> _resultado(BuildContext context, {required String? error, required String exito}) {
  return showProfessionalResultDialog(
    context,
    title: error == null ? 'Hecho' : 'No se pudo completar',
    message: error ?? exito,
    icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
    iconColor: error == null ? AppColors.success : AppColors.error,
  );
}
