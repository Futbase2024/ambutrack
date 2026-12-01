import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'checklist_cabecera_card.dart';
import 'checklist_item_resultado_tile.dart';

/// Items verificados agrupados por categoría (solo lectura)
class ChecklistItemsPorCategoria extends StatelessWidget {
  const ChecklistItemsPorCategoria({super.key, required this.items});

  final List<ItemChecklistEntity> items;

  @override
  Widget build(BuildContext context) {
    // Agrupar por categoría manteniendo el orden de aparición
    final Map<CategoriaChecklist, List<ItemChecklistEntity>> itemsPorCategoria =
        <CategoriaChecklist, List<ItemChecklistEntity>>{};
    for (final ItemChecklistEntity item in items) {
      itemsPorCategoria.putIfAbsent(item.categoria, () => <ItemChecklistEntity>[]).add(item);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Items Verificados', style: AppTextStyles.titleSmall),
        const SizedBox(height: 12),
        for (final MapEntry<CategoriaChecklist, List<ItemChecklistEntity>> entry in itemsPorCategoria.entries) ...[
          _CategoriaCard(categoria: entry.key, items: entry.value),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// Card desplegable de una categoría con sus items
class _CategoriaCard extends StatelessWidget {
  const _CategoriaCard({required this.categoria, required this.items});

  final CategoriaChecklist categoria;
  final List<ItemChecklistEntity> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: checklistDetalleCardShape(),
      child: ExpansionTile(
        title: Text(categoria.nombre, style: AppTextStyles.subtitle),
        subtitle: Text('${items.length} items'),
        children: [
          for (final ItemChecklistEntity item in items) ChecklistItemResultadoTile(item: item),
        ],
      ),
    );
  }
}

/// Card con las observaciones generales del checklist
class ChecklistObservacionesCard extends StatelessWidget {
  const ChecklistObservacionesCard({super.key, required this.observaciones});

  final String observaciones;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: checklistDetalleCardShape(),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.comment, color: AppColors.gray600, size: 20),
                const SizedBox(width: 12),
                Text('Observaciones Generales', style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 12),
            Text(observaciones, style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray700)),
          ],
        ),
      ),
    );
  }
}
