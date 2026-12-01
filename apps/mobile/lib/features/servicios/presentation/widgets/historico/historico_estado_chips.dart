import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../estado_traslado_ui.dart';
import 'historico_filtro.dart';

/// Chips horizontales de filtro por estado ("TODOS" + cada estado)
class HistoricoEstadoChips extends StatelessWidget {
  const HistoricoEstadoChips({super.key, required this.seleccionado, required this.onChanged});

  final EstadoTraslado? seleccionado;
  final ValueChanged<EstadoTraslado?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingMedium, vertical: AppSizes.paddingSmall),
        children: <Widget>[
          _Chip(label: 'TODOS', seleccionado: seleccionado == null, onTap: () => onChanged(null)),
          for (final EstadoTraslado e in HistoricoFiltro.estados)
            _Chip(label: e.label, seleccionado: seleccionado == e, color: e.color, onTap: () => onChanged(e)),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.seleccionado, required this.onTap, this.color = AppColors.primary});

  final String label;
  final bool seleccionado;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSizes.spacingSmall),
      child: Semantics(
        selected: seleccionado,
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingMedium),
            decoration: BoxDecoration(
              color: seleccionado ? color : color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: seleccionado ? color : color.withValues(alpha: 0.3)),
            ),
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: seleccionado ? Colors.white : color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
