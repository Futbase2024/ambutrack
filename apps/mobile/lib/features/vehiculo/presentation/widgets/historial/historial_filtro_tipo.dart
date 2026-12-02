import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Filtro horizontal por tipo de checklist (null = todos).
class HistorialFiltroTipo extends StatelessWidget {
  const HistorialFiltroTipo({super.key, required this.filtroSeleccionado, required this.onChanged});

  final TipoChecklist? filtroSeleccionado;
  final ValueChanged<TipoChecklist?> onChanged;

  static const List<(TipoChecklist?, String)> _opciones = <(TipoChecklist?, String)>[
    (null, 'Todos'),
    (TipoChecklist.mensual, 'Mensual'),
    (TipoChecklist.preServicio, 'Pre-Servicio'),
    (TipoChecklist.postServicio, 'Post-Servicio'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filtrar por tipo:',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray900, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (TipoChecklist? tipo, String label) in _opciones)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSizes.spacingSmall),
                    child: _FiltroChip(
                      label: label,
                      isSelected: filtroSeleccionado == tipo,
                      onTap: () => onChanged(tipo),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FiltroChip extends StatelessWidget {
  const _FiltroChip({required this.label, required this.isSelected, required this.onTap});

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingMedium, vertical: AppSizes.paddingSmall),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.gray100,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.gray700,
            ),
          ),
        ),
      ),
    );
  }
}
