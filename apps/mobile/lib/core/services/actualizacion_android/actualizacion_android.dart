import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../app/flavors.dart';
import '../../theme/app_colors.dart';
import '../../widgets/dialogs/professional_result_dialog.dart';
import 'actualizacion_android_service.dart';
import 'info_actualizacion.dart';
import 'widgets/dialogo_actualizacion_disponible.dart';
import 'widgets/dialogo_descarga_actualizacion.dart';

/// Autoactualización de la app Android fuera de Google Play.
///
/// Comprueba `version.json` al arrancar y cada vez que la app vuelve a primer plano
/// (las tablets pasan días sin cerrarse). Solo actúa en Android con el flavor prod.
class ActualizacionAndroid with WidgetsBindingObserver {
  ActualizacionAndroid({
    required BuildContext? Function() contexto,
    required bool Function() puedeMostrar,
    ActualizacionAndroidService? servicio,
  })  : _contexto = contexto,
        _puedeMostrar = puedeMostrar,
        _servicio = servicio ?? ActualizacionAndroidService();

  final BuildContext? Function() _contexto;
  final bool Function() _puedeMostrar;
  final ActualizacionAndroidService _servicio;

  /// Las opcionales no se vuelven a ofrecer hasta pasado este tiempo.
  static const Duration _intervalo = Duration(minutes: 30);
  static const Duration _esperaArranque = Duration(seconds: 5);

  bool _enCurso = false;
  DateTime? _ultimaComprobacion;

  /// Obligatoria ya conocida: se vuelve a mostrar sin consultar la red.
  InfoActualizacion? _obligatoriaPendiente;

  bool get _activo => !kIsWeb && Platform.isAndroid && F.appFlavor == Flavor.prod;

  void iniciar() {
    if (!_activo) {
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    unawaited(Future<void>.delayed(_esperaArranque, comprobar));
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(comprobar());
    }
  }

  Future<void> comprobar() async {
    if (_enCurso || !_tocaComprobar()) {
      return;
    }
    _enCurso = true;
    try {
      final InfoActualizacion? info = _obligatoriaPendiente ?? await _servicio.buscarActualizacion();
      final BuildContext? ctx = _contexto();
      if (info == null || ctx == null || !ctx.mounted || !_puedeMostrar()) {
        // Sin versión nueva → no repetir hasta el intervalo; si no se pudo mostrar, reintentar al volver
        if (info == null) {
          _ultimaComprobacion = DateTime.now();
        }
        return;
      }
      _ultimaComprobacion = DateTime.now();
      if (info.obligatoria) {
        _obligatoriaPendiente = info;
      }
      if (await mostrarDialogoActualizacionDisponible(ctx, info)) {
        await _descargarEInstalar(info);
      }
    } on Object catch (e) {
      debugPrint('⚠️ [Actualización] No se pudo comprobar: $e');
    } finally {
      _enCurso = false;
    }
  }

  bool _tocaComprobar() {
    final DateTime? ultima = _ultimaComprobacion;
    return _obligatoriaPendiente != null || ultima == null || DateTime.now().difference(ultima) >= _intervalo;
  }

  Future<void> _descargarEInstalar(InfoActualizacion info) async {
    final BuildContext? ctx = _contexto();
    if (ctx == null || !ctx.mounted) {
      return;
    }
    final File? apk = await mostrarDialogoDescargaActualizacion(
      ctx,
      descargar: (ValueChanged<double> onProgreso) => _servicio.descargarApk(info, onProgreso: onProgreso),
    );
    if (apk == null) {
      await _avisar(
        titulo: 'No se pudo descargar',
        mensaje: 'Revisa la conexión a internet. Volveremos a intentarlo cuando vuelvas a la aplicación.',
        icono: Icons.wifi_off_rounded,
        color: AppColors.error,
      );
      _ultimaComprobacion = null;
      return;
    }

    final ResultadoInstalacion resultado = await _servicio.instalar(apk);
    switch (resultado) {
      case ResultadoInstalacion.instaladorAbierto:
        return;
      case ResultadoInstalacion.sinPermiso:
        _ultimaComprobacion = null;
        await _avisar(
          titulo: 'Falta un permiso',
          mensaje: 'Para actualizar, activa "Permitir de esta fuente" para EmerTrack en los ajustes '
              'de Android y vuelve a la aplicación.',
          icono: Icons.warning_amber_rounded,
          color: AppColors.warning,
        );
      case ResultadoInstalacion.error:
        _ultimaComprobacion = null;
        await _avisar(
          titulo: 'No se pudo instalar',
          mensaje: 'No se ha podido abrir el instalador de Android. Inténtalo de nuevo más tarde.',
          icono: Icons.error_outline,
          color: AppColors.error,
        );
    }
  }

  Future<void> _avisar({
    required String titulo,
    required String mensaje,
    required IconData icono,
    required Color color,
  }) async {
    final BuildContext? ctx = _contexto();
    if (ctx == null || !ctx.mounted) {
      return;
    }
    await showProfessionalResultDialog(ctx, title: titulo, message: mensaje, icon: icono, iconColor: color);
  }
}
