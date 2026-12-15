import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../domain/repositories/jefatura_personal_repository.dart';
import '../cubit/jp_cuadrante_cubit.dart';
import '../cubit/jp_fichajes_cubit.dart';
import '../cubit/jp_solicitudes_cubit.dart';
import 'jp_corregir_sheet.dart';
import 'jp_formato.dart';
import 'jp_motivo_sheet.dart';

/// Ejecuta [accion] con diálogo de carga y muestra el resultado (null = éxito)
Future<void> _ejecutar(
  BuildContext context, {
  required String cargando,
  required String exito,
  required String mensajeExito,
  required Future<String?> Function() accion,
}) async {
  final VoidCallback cerrar = showProfessionalLoadingDialog(context, title: cargando);
  final String? error = await accion();
  cerrar();
  if (!context.mounted) {
    return;
  }
  await showProfessionalResultDialog(
    context,
    title: error == null ? exito : 'No se pudo completar',
    message: error ?? mensajeExito,
    icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
    iconColor: error == null ? AppColors.success : AppColors.error,
  );
}

/// Aprobar una solicitud (con confirmación)
Future<void> aprobarSolicitud(BuildContext context, JpSolicitudesCubit cubit, SolicitudPersonalEntity s) async {
  final bool? ok = await showProfessionalConfirmDialog(
    context,
    title: 'Aprobar ${s.motivoNombre.toLowerCase()}',
    message:
        '${s.esPropia ? 'Es tu propia solicitud. ' : ''}'
        '${JpFormato.mayus(s.personalNombre)}: ${JpFormato.rango(s.fechaInicio, s.fechaFin)}'
        '${s.dias != null ? ' (${s.dias} días)' : ''}.',
    confirmLabel: 'Aprobar',
    cancelLabel: 'Cancelar',
    icon: Icons.check_circle_outline,
    iconColor: AppColors.success,
  );
  if (ok != true || !context.mounted) {
    return;
  }
  await _ejecutar(
    context,
    cargando: 'Aprobando solicitud...',
    exito: 'Solicitud aprobada',
    mensajeExito: s.esPropia ? 'Tu solicitud ha quedado aprobada.' : 'Se ha avisado al trabajador.',
    accion: () => cubit.resolver(s, aprobar: true),
  );
}

/// Rechazar una solicitud (motivo obligatorio)
Future<void> rechazarSolicitud(BuildContext context, JpSolicitudesCubit cubit, SolicitudPersonalEntity s) async {
  final String? motivo = await pedirMotivoJefatura(
    context,
    titulo: 'Rechazar solicitud',
    descripcion:
        'Indica el motivo del rechazo para ${JpFormato.mayus(s.personalNombre)} '
        '(${s.motivoNombre}). El trabajador lo verá.',
    confirmar: 'Confirmar rechazo',
  );
  if (motivo == null || !context.mounted) {
    return;
  }
  await _ejecutar(
    context,
    cargando: 'Rechazando solicitud...',
    exito: 'Solicitud rechazada',
    mensajeExito: 'Se ha avisado al trabajador con el motivo.',
    accion: () => cubit.resolver(s, aprobar: false, motivo: motivo),
  );
}

/// Validar o rechazar un inicio de turno fuera de base
Future<void> validarInicioFueraBase(
  BuildContext context,
  JpFichajesCubit cubit,
  FichajeJefaturaEntity f, {
  required bool aprobar,
}) async {
  String? motivo;
  if (aprobar) {
    final bool? ok = await showProfessionalConfirmDialog(
      context,
      title: 'Validar inicio de turno',
      message: '${JpFormato.mayus(f.personalNombre)} inició turno fuera de base. ¿Lo das por válido?',
      confirmLabel: 'Validar',
      cancelLabel: 'Cancelar',
      icon: Icons.verified_outlined,
      iconColor: AppColors.success,
    );
    if (ok != true) {
      return;
    }
  } else {
    motivo = await pedirMotivoJefatura(
      context,
      titulo: 'Rechazar inicio de turno',
      descripcion: 'Indica el motivo para ${JpFormato.mayus(f.personalNombre)}. El trabajador lo recibirá.',
      confirmar: 'Confirmar rechazo',
    );
    if (motivo == null) {
      return;
    }
  }
  if (!context.mounted) {
    return;
  }
  await _ejecutar(
    context,
    cargando: aprobar ? 'Validando...' : 'Rechazando...',
    exito: aprobar ? 'Inicio validado' : 'Inicio rechazado',
    mensajeExito: 'Se ha avisado al trabajador.',
    accion: () =>
        cubit.resolver(f, aprobar ? AccionFichajeJefatura.aprobar : AccionFichajeJefatura.rechazar, motivo: motivo),
  );
}

/// Corregir entrada y salida de una jornada (motivo obligatorio, queda auditado)
Future<void> corregirFichaje(BuildContext context, JpFichajesCubit cubit, FichajeJefaturaEntity f) async {
  final JpCorreccion? c = await pedirCorreccionFichaje(context, f);
  if (c == null || !context.mounted) {
    return;
  }
  await _ejecutar(
    context,
    cargando: 'Guardando corrección...',
    exito: 'Fichaje corregido',
    mensajeExito:
        'Jornada de ${JpFormato.diaHora(c.entrada)} a ${JpFormato.diaHora(c.salida)}. '
        'Queda constancia de la corrección y se ha avisado al trabajador.',
    accion: () => cubit.corregir(f, entrada: c.entrada, salida: c.salida, motivo: c.motivo),
  );
}

/// Asignar un hueco del cuadrante al trabajador elegido (con confirmación)
Future<void> asignarHueco(
  BuildContext context,
  JpCuadranteCubit cubit, {
  required CoberturaFranjaEntity franja,
  required CandidatoHuecoEntity candidato,
  String? dotacionId,
}) async {
  final String dia = JpFormato.diaLargo(cubit.state.fecha);
  final bool? ok = await showProfessionalConfirmDialog(
    context,
    title: 'Asignar turno',
    message:
        '${JpFormato.mayus(candidato.nombre)} cubrirá el turno de ${franja.franja.etiqueta.toLowerCase()} '
        'del $dia${franja.horario == null ? '' : ' (${franja.horario})'}.'
        '${candidato.descansoOk ? '' : ' Atención: no respeta las 12 h de descanso con otro turno.'}',
    confirmLabel: 'Asignar',
    cancelLabel: 'Cancelar',
    icon: Icons.person_add_alt_1_outlined,
    iconColor: AppColors.primary,
  );
  if (ok != true || !context.mounted) {
    return;
  }
  await _ejecutar(
    context,
    cargando: 'Asignando turno...',
    exito: 'Turno asignado',
    mensajeExito: 'Se ha creado el turno y se ha avisado al trabajador.',
    accion: () => cubit.asignar(franja: franja.franja, personalId: candidato.personalId, dotacionId: dotacionId),
  );
}

/// Abre el justificante adjunto de una solicitud en el visor del sistema
Future<void> abrirJustificante(BuildContext context, String ref) async {
  final VoidCallback cerrar = showProfessionalLoadingDialog(context, title: 'Abriendo justificante...');
  bool abierto = false;
  try {
    final String? url = await getIt<JefaturaPersonalRepository>().urlJustificante(ref);
    abierto = url != null && await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('❌ abrirJustificante: $e');
  }
  cerrar();
  if (abierto || !context.mounted) {
    return;
  }
  await showProfessionalResultDialog(
    context,
    title: 'No se pudo abrir',
    message: 'El justificante no está disponible en el almacenamiento. Consúltalo desde la web.',
    icon: Icons.error_outline,
    iconColor: AppColors.error,
  );
}
