import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Pestañas de la ficha del vehículo
enum FichaTab {
  general('General'),
  documentacion('Documentación'),
  its('ITS'),
  mantenimiento('Mantenimiento'),
  averias('Averías'),
  consumo('Consumo y Km'),
  equipamiento('Equipamiento'),
  historial('Historial');

  const FichaTab(this.label);

  final String label;
}

/// Barra de pestañas subrayada (estilo del sistema de diseño)
class FichaTabBar extends StatelessWidget {
  const FichaTabBar({required this.actual, required this.onChanged, this.contadores = const <FichaTab, int>{}, super.key});

  final FichaTab actual;
  final ValueChanged<FichaTab> onChanged;

  /// Elementos pendientes por pestaña (se muestran como contador)
  final Map<FichaTab, int> contadores;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            for (final FichaTab t in FichaTab.values)
              _TabItem(
                tab: t,
                activa: t == actual,
                contador: contadores[t] ?? 0,
                onTap: () => onChanged(t),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.tab, required this.activa, required this.contador, required this.onTap});

  final FichaTab tab;
  final bool activa;
  final int contador;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = activa ? AppColors.primary : AppColors.onSurfaceMuted;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: activa ? AppColors.primary : Colors.transparent, width: 2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              tab.label,
              style: AppTypography.bodyMedium.copyWith(
                color: color,
                fontWeight: activa ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            if (contador > 0) ...<Widget>[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(999)),
                child: Text('$contador', style: AppTypography.label.copyWith(color: AppColors.warning)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
