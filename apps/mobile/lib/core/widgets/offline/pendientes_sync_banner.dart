import 'package:material_ui/material_ui.dart';

import '../../di/injection.dart';
import '../../services/cola_offline_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text_styles.dart';

/// Banner "N cambios pendientes de enviar" (cola offline)
///
/// Se oculta solo cuando no hay pendientes. [onReintentar] fuerza el envío.
class PendientesSyncBanner extends StatelessWidget {
  const PendientesSyncBanner({super.key, this.onReintentar, this.cola});

  final Future<void> Function()? onReintentar;

  /// Inyectable para tests; por defecto la instancia global
  final ColaOfflineService? cola;

  @override
  Widget build(BuildContext context) {
    final ColaOfflineService servicio = cola ?? getIt<ColaOfflineService>();
    return ListenableBuilder(
      listenable: servicio,
      builder: (BuildContext context, _) {
        final int total = servicio.total;
        return AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: total == 0 ? const SizedBox(width: double.infinity) : _Banner(total: total, onReintentar: onReintentar),
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.total, this.onReintentar});

  final int total;
  final Future<void> Function()? onReintentar;

  @override
  Widget build(BuildContext context) {
    final String texto = total == 1
        ? '1 cambio guardado sin conexión. Se enviará automáticamente.'
        : '$total cambios guardados sin conexión. Se enviarán automáticamente.';
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: AppColors.warning.withValues(alpha: 0.15),
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingMedium, vertical: AppSizes.paddingSmall),
        child: Row(
          children: <Widget>[
            const Icon(Icons.cloud_upload_outlined, color: AppColors.warning),
            const SizedBox(width: AppSizes.spacingSmall),
            Expanded(
              child: Text(texto, style: AppTextStyles.caption.copyWith(color: AppColors.gray800)),
            ),
            if (onReintentar != null)
              TextButton(
                onPressed: onReintentar,
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: const Text('Enviar'),
              ),
          ],
        ),
      ),
    );
  }
}
