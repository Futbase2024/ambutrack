import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../../core/services/ubicacion_rapida.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/error_mapper.dart';
import '../../../../../core/widgets/dialogs/dialogs.dart';
import '../../cubit/incidencia_servicio_cubit.dart';
import 'reportar_incidencia_sheet.dart';

/// Flujo completo de "Reportar incidencia" del conductor
///
/// 1. Panel con mensajes predefinidos (un toque) + nota.
/// 2. Hora, GPS y usuario automáticos.
/// 3. Envío a coordinación (o cola offline si no hay red).
/// 4. Diálogo profesional con el resultado.
class ReportarIncidenciaFlow {
  const ReportarIncidenciaFlow._();

  /// Errores de negocio de la RPC: su mensaje es claro para el conductor
  static const Set<String> _codigosConMensaje = <String>{'22023', 'P0002', '23505', '42501'};

  static Future<void> ejecutar(
    BuildContext context, {
    required TrasladoEntity traslado,
    PacienteEntity? paciente,
  }) async {
    final IncidenciaServicioCubit cubit = context.read<IncidenciaServicioCubit>();
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);

    final ReporteIncidenciaDatos? datos =
        await _pedirDatos(context, cubit: cubit, navigator: navigator, traslado: traslado, paciente: paciente);
    if (datos == null || !context.mounted) return;

    final VoidCallback cerrarCarga = showProfessionalLoadingDialog(
      context,
      title: 'Enviando a coordinación',
      message: 'Registrando hora y ubicación…',
      color: AppColors.warning,
    );
    final bool enCola;
    try {
      final UbicacionEntity? ubicacion = await UbicacionRapida.obtener();
      enCola = await cubit.reportar(motivo: datos.motivo, nota: datos.nota, ubicacion: ubicacion);
    } catch (e) {
      cerrarCarga();
      unawaited(HapticFeedback.vibrate());
      await _error(navigator, _mensajeError(e));
      return;
    }
    cerrarCarga();
    unawaited(HapticFeedback.mediumImpact());
    if (!navigator.mounted) return;

    await showProfessionalResultDialog(
      navigator.context,
      title: enCola ? 'Guardada sin conexión' : 'Incidencia enviada',
      message: enCola
          ? 'La incidencia se ha guardado en el móvil con la hora real. '
              'Se enviará a coordinación en cuanto haya cobertura.'
          : 'Coordinación ha recibido el aviso. Te responderá en esta pantalla y con una notificación.',
      icon: enCola ? Icons.cloud_upload_outlined : Icons.check_circle_outline,
      iconColor: enCola ? AppColors.warning : AppColors.success,
    );
  }

  /// Editar la incidencia pendiente: cambiar el mensaje y/o la nota
  static Future<void> editar(
    BuildContext context, {
    required TrasladoEntity traslado,
    PacienteEntity? paciente,
  }) async {
    final IncidenciaServicioCubit cubit = context.read<IncidenciaServicioCubit>();
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    final IncidenciaTrasladoEntity? actual = cubit.state.pendiente;
    if (actual == null) return;

    final ReporteIncidenciaDatos? datos = await _pedirDatos(
      context,
      cubit: cubit,
      navigator: navigator,
      traslado: traslado,
      paciente: paciente,
      motivoInicialId: actual.motivoId,
      notaInicial: actual.notaConductor,
    );
    if (datos == null || !context.mounted) return;

    final VoidCallback cerrarCarga = showProfessionalLoadingDialog(
      context,
      title: 'Actualizando incidencia',
      message: 'Avisando a coordinación del cambio…',
      color: AppColors.warning,
    );
    try {
      await cubit.editar(motivo: datos.motivo, nota: datos.nota);
    } catch (e) {
      cerrarCarga();
      await _error(navigator, _mensajeError(e));
      return;
    }
    cerrarCarga();
    unawaited(HapticFeedback.mediumImpact());
    if (!navigator.mounted) return;
    await showProfessionalResultDialog(
      navigator.context,
      title: 'Incidencia actualizada',
      message: 'Coordinación ha recibido el cambio. El mensaje anterior queda guardado en el historial.',
      icon: Icons.check_circle_outline,
      iconColor: AppColors.success,
    );
  }

  /// Carga los mensajes y abre el panel (vacío o con los valores actuales)
  static Future<ReporteIncidenciaDatos?> _pedirDatos(
    BuildContext context, {
    required IncidenciaServicioCubit cubit,
    required NavigatorState navigator,
    required TrasladoEntity traslado,
    PacienteEntity? paciente,
    String? motivoInicialId,
    String? notaInicial,
  }) async {
    final List<MotivoIncidenciaTrasladoEntity> motivos;
    try {
      motivos = await cubit.motivos();
    } catch (e) {
      await _error(navigator, ErrorMapper.mensaje(e, accion: 'cargar los mensajes'));
      return null;
    }
    if (!context.mounted) return null;

    final PacienteEntity? p = paciente ?? traslado.paciente;
    return ReportarIncidenciaSheet.mostrar(
      context,
      motivos: motivos,
      pacienteNombre: (traslado.pacienteNombre ?? 'Paciente').toUpperCase(),
      telefonos: <String?>[p?.telefonoMovil, p?.telefonoFijo]
          .whereType<String>()
          .where((String t) => t.trim().isNotEmpty)
          .toSet()
          .toList(),
      motivoInicialId: motivoInicialId,
      notaInicial: notaInicial,
    );
  }

  /// "Paciente localizado": cierra la incidencia y sigue el servicio
  static Future<void> cerrar(BuildContext context) async {
    final IncidenciaServicioCubit cubit = context.read<IncidenciaServicioCubit>();
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    final bool? ok = await showProfessionalConfirmDialog(
      context,
      title: '¿Paciente localizado?',
      message: 'Se cerrará la incidencia y se avisará a coordinación de que continúas con el servicio.',
      confirmLabel: 'Sí, continuar',
      cancelLabel: 'Cancelar',
      icon: Icons.person_pin_circle_outlined,
      iconColor: AppColors.success,
    );
    if (ok != true) return;
    try {
      await cubit.cerrar();
    } catch (e) {
      await _error(navigator, _mensajeError(e));
    }
  }

  static String _mensajeError(Object e) {
    if (e is PostgrestException && _codigosConMensaje.contains(e.code)) return e.message;
    return ErrorMapper.mensaje(e, accion: 'enviar la incidencia');
  }

  static Future<void> _error(NavigatorState navigator, String mensaje) async {
    if (!navigator.mounted) return;
    await showProfessionalResultDialog(
      navigator.context,
      title: 'No se pudo enviar',
      message: mensaje,
      icon: Icons.error_outline,
      iconColor: AppColors.error,
    );
  }
}
