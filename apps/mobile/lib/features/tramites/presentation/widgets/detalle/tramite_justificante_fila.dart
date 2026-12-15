import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/dialogs/professional_result_dialog.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/repositories/ausencias_repository.dart';

/// Fila del justificante adjunto: al tocarla abre el archivo con una URL firmada
class TramiteJustificanteFila extends StatelessWidget {
  const TramiteJustificanteFila({super.key, required this.path, this.nombre});

  /// Ruta en el bucket de justificantes
  final String path;

  /// Nombre original del archivo
  final String? nombre;

  bool get _esPdf => (nombre ?? path).toLowerCase().endsWith('.pdf');

  Future<void> _abrir(BuildContext context) async {
    try {
      final String url = await getIt<AusenciasRepository>().getUrlJustificante(path);
      final bool ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok) throw StateError('No hay ninguna aplicación para abrir el justificante');
    } catch (e) {
      debugPrint('❌ TramiteJustificanteFila: no se pudo abrir el justificante: $e');
      if (context.mounted) {
        await showProfessionalResultDialog(
          context,
          title: 'No se pudo abrir',
          message: 'No se pudo abrir el justificante adjunto. Comprueba tu conexión e inténtalo de nuevo.',
          icon: Icons.error_outline,
          iconColor: AppColors.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String nombreVisible = nombre ?? path.split('/').last;
    return AppTarjeta(
      onTap: () => _abrir(context),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(10)),
            child: Icon(
              _esPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
              size: 22,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  nombreVisible,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w500),
                ),
                Text('Justificante adjunto', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
              ],
            ),
          ),
          const Icon(Icons.download_rounded, size: 22, color: AppColors.primary),
        ],
      ),
    );
  }
}
