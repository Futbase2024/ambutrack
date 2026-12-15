import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/rol_label.dart';
import '../../../../../core/widgets/dialogs/professional_confirm_dialog.dart';
import '../../../../../core/widgets/dialogs/professional_result_dialog.dart';
import '../../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../auth/presentation/bloc/auth_state.dart';
import '../../../domain/repositories/turno_actual_repository.dart';
import '../../bloc/registro_horario_event.dart';
import 'iniciar_turno_sheet.dart';

/// Pide al usuario los datos para iniciar turno y devuelve el evento a lanzar
///
/// - Puestos sin vehículo (jefaturas, administración, coordinación): confirmación simple,
///   salvo que la ficha de personal sea de categoría operativa (TES, conductor...).
/// - Resto: asistente completo "Iniciar turno" (turno, vehículo, km, checklist...).
/// - Con ausencia o vacaciones aprobadas hoy no se puede iniciar: coordinación debe anularla.
/// Devuelve null si el usuario cancela o no puede iniciar.
Future<RegistroHorarioEvent?> solicitarInicioTurno(
  BuildContext context, {
  required String idPersonal,
  required double? latitud,
  required double? longitud,
  required double? precisionGps,
  String? observaciones,
}) async {
  if (await _bloqueadoPorAusencia(context) || !context.mounted) {
    return null;
  }

  final AuthState auth = context.read<AuthBloc>().state;
  final List<String> roles = auth is AuthAuthenticated ? auth.user.roles : const <String>[];
  final String? categoria = auth is AuthAuthenticated ? auth.personal?.categoria : null;

  if (rolFichaSinVehiculo(roles, categoria: categoria)) {
    final bool? confirmado = await showProfessionalConfirmDialog(
      context,
      title: 'Iniciar jornada',
      message: latitud != null
          ? 'Se registrará tu entrada con la ubicación actual.'
          : 'Se registrará tu entrada sin ubicación GPS.',
      confirmLabel: 'Fichar entrada',
      cancelLabel: 'Cancelar',
      icon: Icons.login_rounded,
      iconColor: AppColors.primary,
    );
    if (confirmado != true) {
      return null;
    }
    return FicharEntradaSinVehiculo(
      latitud: latitud,
      longitud: longitud,
      precisionGps: precisionGps,
      observaciones: observaciones,
    );
  }

  final InicioTurnoSeleccion? seleccion = await showIniciarTurnoSheet(
    context,
    idPersonal: idPersonal,
    latitud: latitud,
    longitud: longitud,
  );
  if (seleccion == null) {
    return null;
  }
  return FicharEntrada(
    latitud: latitud,
    longitud: longitud,
    precisionGps: precisionGps,
    seleccion: seleccion,
    observaciones: observaciones,
  );
}

/// true si hoy tiene una ausencia o vacaciones aprobadas (y se lo explica).
/// Sin conexión no se bloquea: el fichaje se guarda y coordinación lo verá marcado en el cuadrante.
Future<bool> _bloqueadoPorAusencia(BuildContext context) async {
  String? motivo;
  try {
    motivo = await getIt<TurnoActualRepository>().obtenerMotivoAusenciaHoy().timeout(const Duration(seconds: 6));
  } catch (e) {
    debugPrint('⚠️ [solicitarInicioTurno] No se pudo comprobar la ausencia de hoy: $e');
    return false;
  }
  if (motivo == null || !context.mounted) {
    return false;
  }
  await showProfessionalResultDialog(
    context,
    title: 'Hoy no puedes iniciar turno',
    message: 'Tienes "$motivo" aprobado para hoy.\n\n'
        'Si vas a trabajar, pide a coordinación que anule o modifique la ausencia y vuelve a intentarlo.',
    icon: Icons.event_busy_rounded,
    iconColor: AppColors.warning,
  );
  return true;
}
