import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/jp_fichajes_cubit.dart';
import '../cubit/jp_solicitudes_cubit.dart';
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
    message: '${s.esPropia ? 'Es tu propia solicitud. ' : ''}'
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
    descripcion: '${JpFormato.mayus(s.personalNombre)} · ${s.motivoNombre}. El trabajador verá el motivo.',
    confirmar: 'Rechazar',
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
      descripcion: 'El trabajador recibirá el motivo.',
      confirmar: 'Rechazar',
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
    accion: () => cubit.resolver(f, aprobar ? AccionFichajeJefatura.aprobar : AccionFichajeJefatura.rechazar,
        motivo: motivo),
  );
}

/// Cerrar una jornada abierta a la hora prevista de fin (motivo obligatorio)
Future<void> cerrarJornada(BuildContext context, JpFichajesCubit cubit, FichajeJefaturaEntity f) async {
  final DateTime? fin = f.finPrevisto;
  final String hora = fin == null ? 'ahora' : 'a las ${JpFormato.hora(fin)} (fin previsto)';
  final String? motivo = await pedirMotivoJefatura(
    context,
    titulo: 'Cerrar jornada',
    descripcion: 'Se registrará la salida de ${JpFormato.mayus(f.personalNombre)} $hora y se le avisará.',
    confirmar: 'Cerrar jornada',
    color: AppColors.warning,
  );
  if (motivo == null || !context.mounted) {
    return;
  }
  await _ejecutar(
    context,
    cargando: 'Cerrando jornada...',
    exito: 'Jornada cerrada',
    mensajeExito: 'Salida registrada. El trabajador ha sido avisado.',
    accion: () => cubit.resolver(f, AccionFichajeJefatura.cerrar, motivo: motivo, horaSalida: fin),
  );
}
