import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Tile de un item verificado (solo lectura): icono, nombre, badge y observaciones
class ChecklistItemResultadoTile extends StatelessWidget {
  const ChecklistItemResultadoTile({super.key, required this.item});

  final ItemChecklistEntity item;

  @override
  Widget build(BuildContext context) {
    final Color color = _colorResultado(item.resultado);
    final String? observaciones = item.observaciones;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingMedium, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.gray200, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_iconoResultado(item.resultado), color: color, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.itemNombre,
                  style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w500, color: AppColors.gray900),
                ),
              ),
              _ResultadoBadge(texto: item.resultado.nombre, color: color),
            ],
          ),
          if (observaciones != null && observaciones.isNotEmpty) ...[
            const SizedBox(height: AppSizes.spacingSmall),
            _ObservacionItem(texto: observaciones),
          ],
        ],
      ),
    );
  }

  Color _colorResultado(ResultadoItem resultado) {
    switch (resultado) {
      case ResultadoItem.presente:
        return AppColors.success;
      case ResultadoItem.ausente:
        return AppColors.error;
      case ResultadoItem.noAplica:
        return AppColors.gray400;
    }
  }

  IconData _iconoResultado(ResultadoItem resultado) {
    switch (resultado) {
      case ResultadoItem.presente:
        return Icons.check_circle;
      case ResultadoItem.ausente:
        return Icons.cancel;
      case ResultadoItem.noAplica:
        return Icons.remove_circle_outline;
    }
  }
}

/// Badge del resultado ajustado al texto
class _ResultadoBadge extends StatelessWidget {
  const _ResultadoBadge({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          ),
          child: Text(texto, style: AppTextStyles.overline.copyWith(color: color, letterSpacing: 0)),
        ),
      ),
    );
  }
}

/// Recuadro con las observaciones de un item
class _ObservacionItem extends StatelessWidget {
  const _ObservacionItem({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.comment, size: AppSizes.iconSmall, color: AppColors.gray600),
          const SizedBox(width: AppSizes.spacingSmall),
          Expanded(
            child: Text(
              texto,
              style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.gray700),
            ),
          ),
        ],
      ),
    );
  }
}
