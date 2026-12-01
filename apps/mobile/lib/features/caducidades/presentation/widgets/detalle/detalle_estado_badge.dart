import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Badge del estado de caducidad (OK, Próximo, Crítico, Caducado, N/A)
class DetalleEstadoBadge extends StatelessWidget {
  const DetalleEstadoBadge({super.key, required this.estadoCaducidad});

  final String? estadoCaducidad;

  @override
  Widget build(BuildContext context) {
    final _EstiloBadge estilo = _EstiloBadge.de(estadoCaducidad ?? 'sin_caducidad');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: estilo.fondo,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: estilo.fondo.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(estilo.icono, size: 18, color: estilo.texto),
          const SizedBox(width: 6),
          Text(
            estilo.label,
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w700,
              color: estilo.texto,
              letterSpacing: 0.3,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Colores, icono y texto del badge según el estado
class _EstiloBadge {
  const _EstiloBadge(this.fondo, this.texto, this.icono, this.label);

  factory _EstiloBadge.de(String estado) {
    switch (estado) {
      case 'ok':
        return const _EstiloBadge(AppColors.success, Colors.white, Icons.check_circle, 'OK');
      case 'proximo':
        return const _EstiloBadge(AppColors.warning, AppColors.gray900, Icons.warning_amber, 'Próximo');
      case 'critico':
        return const _EstiloBadge(AppColors.error, Colors.white, Icons.error, 'Crítico');
      case 'caducado':
        return const _EstiloBadge(AppColors.emergency, Colors.white, Icons.cancel, 'Caducado');
      default:
        return const _EstiloBadge(AppColors.gray500, Colors.white, Icons.info, 'N/A');
    }
  }

  final Color fondo;
  final Color texto;
  final IconData icono;
  final String label;
}
