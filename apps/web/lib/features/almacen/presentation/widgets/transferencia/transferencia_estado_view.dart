import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:material_ui/material_ui.dart';

/// Envoltorio de carga/error para los pasos que dependen de datos remotos
class TransferenciaEstadoView extends StatelessWidget {
  const TransferenciaEstadoView({
    required this.cargando,
    required this.error,
    required this.onReintentar,
    required this.child,
    this.mensajeCarga = 'Cargando vehículos...',
    super.key,
  });

  final bool cargando;
  final String? error;
  final VoidCallback onReintentar;
  final Widget child;
  final String mensajeCarga;

  @override
  Widget build(BuildContext context) {
    if (cargando) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(child: AppLoadingIndicator(message: mensajeCarga, size: 90)),
      );
    }
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            ),
            const SizedBox(height: 16),
            Text(
              error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.gray700, height: 1.4),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(onPressed: onReintentar, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
          ],
        ),
      );
    }
    return child;
  }
}
