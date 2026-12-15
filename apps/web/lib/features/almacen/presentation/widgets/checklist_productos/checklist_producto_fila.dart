import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_searchable_dropdown.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/checklist_productos_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/pages/checklist_productos_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Un ítem del checklist con el selector del producto enlazado
class ChecklistProductoFila extends StatelessWidget {
  const ChecklistProductoFila({
    required this.item,
    required this.productos,
    required this.editable,
    required this.guardando,
    super.key,
  });

  final ItemChecklistProductoEntity item;
  final List<ProductoCatalogoEntity> productos;
  final bool editable;
  final bool guardando;

  ProductoCatalogoEntity? get _actual {
    for (final ProductoCatalogoEntity p in productos) {
      if (p.id == item.productoId) {
        return p;
      }
    }
    return null;
  }

  Future<void> _cambiar(BuildContext context, ProductoCatalogoEntity? producto) async {
    final String? error = await context.read<ChecklistProductosCubit>().enlazar(item, producto);
    if (error != null && context.mounted) {
      await showResultDialog(
        context: context,
        title: 'No se ha guardado el enlace',
        message: error,
        type: ResultType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.itemNombre.toUpperCase(),
                  style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w600, color: AppColors.onSurface),
                ),
                const SizedBox(height: 2),
                Text(
                  '${nombreTipoChecklist(item.tipoChecklist)} · ${item.categoria} · ${item.cantidadRequerida} uds',
                  style: AppTypography.tableCell.copyWith(fontSize: 12, color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (guardando)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          SizedBox(
            width: 380,
            child: AppSearchableDropdown<ProductoCatalogoEntity>(
              value: _actual,
              hint: 'Sin producto enlazado',
              enabled: editable && !guardando,
              items: <AppSearchableDropdownItem<ProductoCatalogoEntity>>[
                for (final ProductoCatalogoEntity p in productos)
                  AppSearchableDropdownItem<ProductoCatalogoEntity>(value: p, label: p.nombre.toUpperCase()),
              ],
              onChanged: (ProductoCatalogoEntity? p) => _cambiar(context, p),
            ),
          ),
        ],
      ),
    );
  }
}
