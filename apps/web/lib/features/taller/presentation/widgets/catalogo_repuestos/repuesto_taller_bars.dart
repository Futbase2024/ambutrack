import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/catalogo_repuestos/repuesto_taller_columns.dart';
import 'package:material_ui/material_ui.dart';

/// Barra de herramientas del catálogo de repuestos
class RepuestoTallerToolbar extends StatelessWidget {
  const RepuestoTallerToolbar({
    required this.hasSelection,
    required this.onNew,
    required this.onEdit,
    required this.onDelete,
    required this.onRefresh,
    required this.onPrint,
    super.key,
  });

  final bool hasSelection;
  final VoidCallback onNew;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onRefresh;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    return GestionToolbar(
      title: 'Repuestos del taller',
      icon: Icons.settings_suggest_outlined,
      groups: <List<GestionToolbarAction>>[
        <GestionToolbarAction>[
          GestionToolbarAction(icon: Icons.add, label: 'Nuevo', primary: true, onPressed: onNew),
          GestionToolbarAction(
            icon: Icons.edit_outlined,
            label: 'Editar',
            tooltip: 'Editar el repuesto seleccionado (doble clic / Intro)',
            onPressed: hasSelection ? onEdit : null,
          ),
          GestionToolbarAction(
            icon: Icons.delete_outline,
            label: 'Eliminar',
            destructive: true,
            onPressed: hasSelection ? onDelete : null,
          ),
        ],
        <GestionToolbarAction>[
          GestionToolbarAction(icon: Icons.refresh, label: 'Actualizar', onPressed: onRefresh),
          GestionToolbarAction(
            icon: Icons.print_outlined,
            label: 'Imprimir',
            tooltip: 'Imprimir o guardar como PDF el listado filtrado',
            onPressed: onPrint,
          ),
        ],
      ],
    );
  }
}

/// Barra de filtros del catálogo de repuestos
class RepuestoTallerFilters extends StatelessWidget {
  const RepuestoTallerFilters({
    required this.searchController,
    required this.onSearchChanged,
    required this.familia,
    required this.onFamiliaChanged,
    required this.stock,
    required this.onStockChanged,
    required this.columnFilters,
    required this.onColumnFiltersChanged,
    required this.onClear,
    super.key,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final FamiliaRepuesto? familia;
  final ValueChanged<FamiliaRepuesto?> onFamiliaChanged;
  final RepuestoStockFiltro stock;
  final ValueChanged<RepuestoStockFiltro> onStockChanged;
  final GestionColumnFilters columnFilters;
  final ValueChanged<GestionColumnFilters> onColumnFiltersChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return GestionFilterBar(
      children: <Widget>[
        GestionSearchField(
          controller: searchController,
          onChanged: onSearchChanged,
          hint: 'Buscar código, nombre, ubicación...',
        ),
        GestionFilterDropdown<FamiliaRepuesto?>(
          label: 'Familia',
          value: familia,
          options: <FamiliaRepuesto?, String>{
            null: 'Todas',
            for (final FamiliaRepuesto f in FamiliaRepuesto.values) f: f.displayName,
          },
          onChanged: onFamiliaChanged,
        ),
        GestionFilterDropdown<RepuestoStockFiltro>(
          label: 'Stock',
          value: stock,
          options: <RepuestoStockFiltro, String>{
            for (final RepuestoStockFiltro s in RepuestoStockFiltro.values) s: s.label,
          },
          onChanged: onStockChanged,
        ),
        GestionColumnFilterChips<RepuestoTallerEntity>(
          filters: columnFilters,
          columns: repuestoTallerColumns,
          onChanged: onColumnFiltersChanged,
        ),
        GestionClearFiltersButton(onPressed: onClear),
      ],
    );
  }
}
