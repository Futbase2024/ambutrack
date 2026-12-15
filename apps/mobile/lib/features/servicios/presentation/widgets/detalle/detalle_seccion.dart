import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Contenedor de tarjeta del detalle (diseño Stitch 03_detalle_traslado):
/// fondo blanco, borde `outline`, radio 16 y separación inferior de 16
class DetalleTarjeta extends StatelessWidget {
  const DetalleTarjeta({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSizes.paddingMedium),
    this.color = AppColors.surfaceCard,
    this.borde = AppColors.outline,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color borde;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSizes.spacingMedium),
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
        border: Border.all(color: borde),
        boxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 2, offset: const Offset(0, 1)),
        ],
      ),
      child: child,
    );
  }
}

/// Tarjeta de sección con título pequeño (icono + etiqueta) y contenido
class DetalleSeccion extends StatelessWidget {
  const DetalleSeccion({
    super.key,
    required this.icon,
    required this.titulo,
    required this.child,
    this.color = AppColors.primary,
  });

  final IconData icon;
  final String titulo;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DetalleTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 18, color: color),
              const SizedBox(width: AppSizes.spacingSmall),
              Text(titulo, style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurfaceMuted)),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Fila icono + etiqueta + valor
class DetalleDato extends StatelessWidget {
  const DetalleDato({super.key, required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: AppColors.onSurfaceMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
              const SizedBox(height: 2),
              Text(value, style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
            ],
          ),
        ),
      ],
    );
  }
}
