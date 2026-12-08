import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Estado vacío del día elegido (diseño Stitch), con "Volver a hoy" si no es hoy
class ServiciosVacio extends StatelessWidget {
  const ServiciosVacio({super.key, required this.esHoy, required this.onVolverHoy});

  final bool esHoy;
  final VoidCallback onVolverHoy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 48),
      child: Column(
        children: <Widget>[
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
            child: const Icon(Icons.event_available_outlined, size: 40, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            esHoy ? 'No tienes servicios para hoy' : 'No tienes servicios para este día',
            textAlign: TextAlign.center,
            style: AppTextStyles.title.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            'Cuando el centro coordinador asigne un traslado, aparecerá aquí automáticamente.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
          ),
          if (!esHoy) ...<Widget>[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onVolverHoy,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                textStyle: AppTextStyles.subtitle,
              ),
              child: const Text('Volver a hoy'),
            ),
          ],
        ],
      ),
    );
  }
}
