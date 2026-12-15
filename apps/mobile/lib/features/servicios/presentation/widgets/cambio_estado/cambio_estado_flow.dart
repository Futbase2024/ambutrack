import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/services/ubicacion_rapida.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../auth/presentation/bloc/auth_state.dart' show AuthAuthenticated;
import '../../bloc/traslados_bloc.dart';
import '../../bloc/traslados_event.dart';
import '../../bloc/traslados_state.dart';
import '../estado_traslado_ui.dart';
import '../lista/servicios_filtro.dart';
import '../traslado_formato.dart';

/// Flujo único de cambio de estado de un traslado (tarjeta y detalle)
///
/// 1. Confirmación (opcional: el detalle usa "deslizar para confirmar").
/// 2. Ubicación rápida (máx. ~6 s, nunca bloquea).
/// 3. Espera el resultado REAL del BLoC (antes: 500 ms fijos).
/// 4. Feedback: vibración + diálogo si falla o si quedó guardado sin conexión.
class CambioEstadoFlow {
  const CambioEstadoFlow._();

  static const Duration _tiempoMaximo = Duration(seconds: 45);
  static bool _enCurso = false;

  /// Devuelve `true` si el cambio se aplicó (en servidor o en cola offline)
  static Future<bool> ejecutar(
    BuildContext context, {
    required TrasladoEntity traslado,
    required EstadoTraslado nuevoEstado,
    bool pedirConfirmacion = true,
  }) async {
    if (_enCurso) return false;
    _enCurso = true;
    try {
      return await _ejecutar(context, traslado, nuevoEstado, pedirConfirmacion);
    } finally {
      _enCurso = false;
    }
  }

  static Future<bool> _ejecutar(
    BuildContext context,
    TrasladoEntity traslado,
    EstadoTraslado nuevoEstado,
    bool pedirConfirmacion,
  ) async {
    // Un traslado de otro día SIEMPRE pide confirmación (aunque el detalle use
    // "deslizar para confirmar"): evita avanzar el traslado equivocado
    final bool otroDia = !ServiciosFiltro.esDeHoy(traslado);
    if (pedirConfirmacion || otroDia) {
      final bool? ok = await showProfessionalConfirmDialog(
        context,
        title: otroDia ? 'Traslado de otro día' : 'Confirmar cambio de estado',
        message: otroDia
            ? 'Este traslado es del ${TrasladoFormato.fecha(traslado)}, NO de hoy.\n\n'
                '¿Seguro que quieres cambiarlo a "${nuevoEstado.label}"?'
            : '¿Confirmas el cambio a "${nuevoEstado.label}"?',
        confirmLabel: 'Confirmar',
        cancelLabel: 'Cancelar',
        icon: otroDia ? Icons.event_busy_outlined : nuevoEstado.icono,
        iconColor: otroDia ? AppColors.warning : nuevoEstado.color,
      );
      if (ok != true || !context.mounted) return false;
    }

    // Se capturan antes de cualquier await: el widget que lanza el flujo puede
    // desmontarse (p. ej. al finalizar, el botón se sustituye por otra tarjeta)
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    final TrasladosBloc bloc = context.read<TrasladosBloc>();
    final String? idUsuario = _idUsuario(context);
    if (idUsuario == null) {
      await _mostrarError(navigator, 'Tu sesión ha caducado. Vuelve a iniciar sesión.');
      return false;
    }

    final VoidCallback cerrarCarga = showProfessionalLoadingDialog(
      context,
      title: 'Cambiando a ${nuevoEstado.label}',
      message: 'Registrando hora y ubicación…',
      color: nuevoEstado.color,
    );

    final TrasladosState resultado;
    try {
      final UbicacionEntity? ubicacion = await UbicacionRapida.obtener();
      final Future<TrasladosState> espera = bloc.stream
          .firstWhere((TrasladosState s) => _esResultado(s, traslado.id))
          .timeout(_tiempoMaximo);
      bloc.add(CambiarEstadoTraslado(
        idTraslado: traslado.id,
        nuevoEstado: nuevoEstado,
        idUsuario: idUsuario,
        ubicacion: ubicacion,
      ));
      resultado = await espera;
    } catch (e) {
      // TimeoutException o StateError (BLoC cerrado durante la espera)
      debugPrint('⚠️ [CambioEstadoFlow] Sin respuesta del BLoC: $e');
      cerrarCarga();
      await _mostrarError(navigator, 'El servidor no responde. Comprueba el estado del traslado antes de reintentar.');
      return false;
    }
    cerrarCarga();

    if (resultado is CambioEstadoFallido) {
      unawaited(HapticFeedback.vibrate());
      await _mostrarError(navigator, resultado.mensaje);
      return false;
    }

    unawaited(HapticFeedback.mediumImpact());
    final EstadoCambiadoSuccess ok = resultado as EstadoCambiadoSuccess;
    if (ok.pendienteSincronizar && navigator.mounted) {
      await showProfessionalResultDialog(
        navigator.context,
        title: 'Guardado sin conexión',
        message: 'El cambio a "${nuevoEstado.label}" se ha guardado en el móvil con la hora real. '
            'Se enviará automáticamente en cuanto haya cobertura.',
        icon: Icons.cloud_upload_outlined,
        iconColor: AppColors.warning,
      );
    }
    return true;
  }

  static bool _esResultado(TrasladosState s, String idTraslado) {
    return (s is EstadoCambiadoSuccess && s.traslado.id == idTraslado) ||
        (s is CambioEstadoFallido && s.idTraslado == idTraslado);
  }

  static String? _idUsuario(BuildContext context) {
    final Object authState = context.read<AuthBloc>().state;
    return authState is AuthAuthenticated ? authState.personal?.id : null;
  }

  static Future<void> _mostrarError(NavigatorState navigator, String mensaje) async {
    if (!navigator.mounted) return;
    await showProfessionalResultDialog(
      navigator.context,
      title: 'No se pudo cambiar el estado',
      message: mensaje,
      icon: Icons.error_outline,
      iconColor: AppColors.error,
    );
  }
}
