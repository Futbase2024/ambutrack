import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

/// Función que descarga el APK informando del progreso (0..1).
typedef DescargaApk = Future<File> Function(ValueChanged<double> onProgreso);

/// Muestra el progreso de la descarga. Se cierra solo: devuelve el APK o `null` si falló.
Future<File?> mostrarDialogoDescargaActualizacion(BuildContext context, {required DescargaApk descargar}) {
  return showDialog<File?>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (dialogContext) => DialogoDescargaActualizacion(descargar: descargar),
  );
}

class DialogoDescargaActualizacion extends StatefulWidget {
  const DialogoDescargaActualizacion({required this.descargar, super.key});

  final DescargaApk descargar;

  @override
  State<DialogoDescargaActualizacion> createState() => _DialogoDescargaActualizacionState();
}

class _DialogoDescargaActualizacionState extends State<DialogoDescargaActualizacion> {
  final ValueNotifier<double> _progreso = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    unawaited(_descargar());
  }

  Future<void> _descargar() async {
    File? apk;
    try {
      apk = await widget.descargar((double valor) => _progreso.value = valor);
    } on Object catch (e) {
      debugPrint('❌ [Actualización] Error descargando el APK: $e');
    }
    if (mounted) {
      Navigator.of(context).pop(apk);
    }
  }

  @override
  void dispose() {
    _progreso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.all(24),
        child: SafeArea(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ValueListenableBuilder<double>(
                valueListenable: _progreso,
                builder: (context, valor, _) => _ContenidoProgreso(valor: valor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContenidoProgreso extends StatelessWidget {
  const _ContenidoProgreso({required this.valor});

  final double valor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.downloading_rounded, size: 30, color: AppColors.primary),
        ),
        const SizedBox(height: 16),
        const Text(
          'Descargando actualización',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.gray900),
        ),
        const SizedBox(height: 8),
        const Text(
          'No cierres la aplicación. Al terminar se abrirá el instalador de Android.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.gray500, height: 1.4),
        ),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: valor > 0 ? valor : null,
            minHeight: 10,
            color: AppColors.primary,
            backgroundColor: AppColors.gray100,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${(valor * 100).round()} %',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.gray700),
        ),
      ],
    );
  }
}
