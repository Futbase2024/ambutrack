import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/jm_vehiculo_detalle_cubit.dart';

/// Abre un documento adjunto del vehículo (con URL firmada si es privado)
Future<void> abrirDocumentoVehiculo(BuildContext context, String url) async {
  try {
    final String accesible = await context.read<JmVehiculoDetalleCubit>().urlDocumento(url);
    final bool ok = await launchUrl(Uri.parse(accesible), mode: LaunchMode.externalApplication);
    if (!ok) {
      throw StateError('No hay ninguna aplicación para abrir el documento');
    }
  } catch (e) {
    debugPrint('❌ [JmAbrirDocumento] No se pudo abrir el documento: $e');
    if (context.mounted) {
      await showProfessionalResultDialog(
        context,
        title: 'No se ha podido abrir',
        message: 'No se ha podido abrir el documento. Inténtalo de nuevo.',
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
    }
  }
}

/// Botón pequeño "Ver" para abrir un documento adjunto
class JmBotonVerDocumento extends StatelessWidget {
  const JmBotonVerDocumento({super.key, required this.url, this.texto = 'Ver'});

  final String url;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => abrirDocumentoVehiculo(context, url),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: const Size(0, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: const Icon(Icons.open_in_new_rounded, size: 16),
      label: Text(texto),
    );
  }
}
