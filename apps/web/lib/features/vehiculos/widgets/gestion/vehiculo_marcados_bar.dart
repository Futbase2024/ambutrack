import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Barra que aparece al marcar vehículos con la casilla (fuera del modo edición):
/// permite imprimir/exportar solo los marcados o quitar las marcas.
class VehiculoMarcadosBar extends StatelessWidget {
  const VehiculoMarcadosBar({
    required this.count,
    required this.onExport,
    required this.onClear,
    super.key,
  });

  /// Vehículos marcados que se ven en la rejilla
  final int count;
  final VoidCallback onExport;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: AppColors.primarySurface,
        border: Border(bottom: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.check_box_outlined, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            '$count ${count == 1 ? 'vehículo marcado' : 'vehículos marcados'}',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.gray800),
          ),
          const SizedBox(width: 16),
          FilledButton.icon(
            onPressed: onExport,
            icon: const Icon(Icons.print_outlined, size: 16),
            label: const Text('Imprimir / exportar marcados'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
              textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: onClear,
            icon: const Icon(Icons.deselect, size: 16),
            label: const Text('Quitar marcas'),
            style: TextButton.styleFrom(foregroundColor: AppColors.gray600),
          ),
        ],
      ),
    );
  }
}
