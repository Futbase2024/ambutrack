import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Tarjeta superior para los estados sin datos: cargando, sin vehículo o error
class VehiculoMensajeCard extends StatelessWidget {
  const VehiculoMensajeCard({
    super.key,
    required this.icono,
    required this.titulo,
    this.detalle,
    this.cargando = false,
    this.color = AppColors.primary,
  });

  /// Estado de carga
  const VehiculoMensajeCard.cargando({super.key})
      : icono = Icons.airport_shuttle_outlined,
        titulo = 'Cargando vehículo...',
        detalle = null,
        cargando = true,
        color = AppColors.primary;

  final IconData icono;
  final String titulo;
  final String? detalle;
  final bool cargando;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final String? textoDetalle = detalle;
    return AppTarjeta(
      radio: 16,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: cargando
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: color),
                    )
                  : Icon(icono, size: 28, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: AppTextStyles.title.copyWith(height: 26 / 20, color: AppColors.onSurface),
            ),
            if (textoDetalle != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                textoDetalle,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
