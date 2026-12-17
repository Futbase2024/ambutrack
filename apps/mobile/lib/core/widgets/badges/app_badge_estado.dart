import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Colores y texto de un badge pill (paleta Stitch)
class AppBadgeEstilo {
  const AppBadgeEstilo._({required this.texto, required this.fondo, required this.colorTexto, this.punto});

  /// Al día / operativo: verde suave
  factory AppBadgeEstilo.ok(String texto) => AppBadgeEstilo._(
        texto: texto,
        fondo: AppColors.secondarySoft,
        colorTexto: AppColors.onSecondary,
        punto: AppColors.secondary,
      );

  /// Próximo a vencer: ámbar
  factory AppBadgeEstilo.aviso(String texto) => AppBadgeEstilo._(
        texto: texto,
        fondo: AppColors.warning.withValues(alpha: 0.15),
        colorTexto: AppColors.onSurface,
        punto: AppColors.warning,
      );

  /// Vencido: rojo
  factory AppBadgeEstilo.error(String texto) => AppBadgeEstilo._(
        texto: texto,
        fondo: AppColors.error.withValues(alpha: 0.15),
        colorTexto: AppColors.onSurface,
        punto: AppColors.error,
      );

  /// En curso (p. ej. solicitud preparada): azul suave
  factory AppBadgeEstilo.info(String texto) => AppBadgeEstilo._(
        texto: texto,
        fondo: AppColors.primarySoft,
        colorTexto: AppColors.onPrimarySoft,
        punto: AppColors.info,
      );

  /// Sin dato: gris sin punto
  factory AppBadgeEstilo.neutro(String texto) => AppBadgeEstilo._(
        texto: texto,
        fondo: AppColors.surfaceSubtle,
        colorTexto: AppColors.onSurfaceMuted,
      );

  final String texto;
  final Color fondo;
  final Color colorTexto;
  final Color? punto;
}

/// Badge pill ajustado al ancho del texto, con punto de color opcional
class AppBadgeEstado extends StatelessWidget {
  const AppBadgeEstado({super.key, required this.estilo});

  final AppBadgeEstilo estilo;

  @override
  Widget build(BuildContext context) {
    final Color? punto = estilo.punto;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: estilo.fondo, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (punto != null) ...<Widget>[
            Container(width: 8, height: 8, decoration: BoxDecoration(color: punto, shape: BoxShape.circle)),
            const SizedBox(width: 6),
          ],
          Text(estilo.texto, style: AppTextStyles.caption.copyWith(fontSize: 13, color: estilo.colorTexto)),
        ],
      ),
    );
  }
}
