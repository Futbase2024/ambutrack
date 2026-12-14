part of 'gestion_grid.dart';

/// Opción de los menús de la rejilla
PopupMenuItem<VoidCallback> _item(IconData icon, String text, VoidCallback action, {bool checked = false}) {
  return PopupMenuItem<VoidCallback>(
    value: action,
    height: 34,
    child: Row(
      children: <Widget>[
        Icon(icon, size: 17, color: checked ? AppColors.primary : AppColors.gray600),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        if (checked) const Icon(Icons.check, size: 16, color: AppColors.primary),
      ],
    ),
  );
}

Future<void> _showMenuAt(BuildContext context, Offset position, List<PopupMenuEntry<VoidCallback>> items) async {
  final RenderBox overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final VoidCallback? action = await showMenu<VoidCallback>(
    context: context,
    position: RelativeRect.fromRect(position & const Size(1, 1), Offset.zero & overlay.size),
    items: items,
  );
  action?.call();
}

/// Abre el diálogo de columnas (orden, visibles, fijadas, densidad)
Future<void> _openColumnsDialog<T>(BuildContext context, _GridView<T> view) async {
  final GestionGridLayout? result = await showGestionGridColumnsDialog<T>(
    context: context,
    columns: view.grid.columns,
    layout: view.controller.layout,
  );
  if (result != null) {
    view.controller.update(result);
  }
}

Future<void> _saveView<T>(BuildContext context, _GridView<T> view) async {
  final String? name = await showGestionSaveViewDialog(
    context: context,
    existing: <String>[for (final GestionGridView v in view.controller.views) v.name],
  );
  if (name != null) {
    view.controller.saveView(name);
  }
}

Future<void> _deleteView<T>(BuildContext context, _GridView<T> view) async {
  final String? name = await showGestionDeleteViewDialog(
    context: context,
    names: <String>[for (final GestionGridView v in view.controller.views) v.name],
  );
  if (name != null) {
    view.controller.deleteView(name);
  }
}

/// Menú del botón "#" de la cabecera
List<PopupMenuEntry<VoidCallback>> _gridMenuItems<T>(
  BuildContext context,
  _GridView<T> view, {
  required bool filterRowVisible,
  VoidCallback? onToggleFilterRow,
}) {
  final _LayoutController<T> ctrl = view.controller;
  final GestionGridLayout layout = ctrl.layout;
  final VoidCallback? toggle = onToggleFilterRow;
  return <PopupMenuEntry<VoidCallback>>[
    if (toggle != null) _item(Icons.filter_list, 'Fila de filtros (Ctrl+Shift+F)', toggle, checked: filterRowVisible),
    if (view.grid.customizable) ...<PopupMenuEntry<VoidCallback>>[
      _item(Icons.view_column_outlined, 'Columnas…', () => _openColumnsDialog<T>(context, view)),
      for (final GestionGridDensity d in GestionGridDensity.values)
        _item(
          Icons.density_small,
          'Filas: ${d.label} (${d.rowHeight.toInt()} px)',
          () => ctrl.setDensity(d),
          checked: view.density == d,
        ),
      if (layout.pinned > 0) _item(Icons.push_pin_outlined, 'Quitar columnas fijadas', ctrl.unpin),
      const PopupMenuDivider(),
      for (final GestionGridView v in ctrl.views)
        _item(Icons.bookmark_outline, 'Vista: ${v.name}', () => ctrl.applyView(v)),
      _item(Icons.bookmark_add_outlined, 'Guardar vista actual…', () => _saveView<T>(context, view)),
      if (ctrl.views.isNotEmpty)
        _item(Icons.bookmark_remove_outlined, 'Eliminar una vista…', () => _deleteView<T>(context, view)),
      const PopupMenuDivider(),
      _item(Icons.restart_alt, 'Restablecer columnas', ctrl.reset),
    ],
  ];
}

/// Menú del clic derecho en la cabecera de la columna [index]
Future<void> _showHeaderMenu<T>(BuildContext context, _GridView<T> view, int index, Offset position) {
  final _LayoutController<T> ctrl = view.controller;
  final GestionGridLayout layout = ctrl.layout;
  final String label = view.grid.columns[index].label;
  final bool pinned = view.cols.any((_Col<T> c) => c.index == index && c.pinned);
  return _showMenuAt(context, position, <PopupMenuEntry<VoidCallback>>[
    PopupMenuItem<VoidCallback>(
      enabled: false,
      height: 28,
      child: Text(label.toUpperCase(), style: _headerStyle.copyWith(color: AppColors.gray500)),
    ),
    if (view.cols.length > 1) _item(Icons.visibility_off_outlined, 'Ocultar columna', () => ctrl.hide(index)),
    _item(Icons.push_pin_outlined, 'Fijar hasta esta columna', () => ctrl.pinUpTo(index), checked: pinned),
    if (layout.pinned > 0) _item(Icons.push_pin, 'Quitar columnas fijadas', ctrl.unpin),
    _item(Icons.fit_screen_outlined, 'Ajustar ancho al contenido', () => ctrl.autofit(index)),
    if (layout.widths.containsKey(label))
      _item(Icons.width_normal_outlined, 'Ancho automático', () => ctrl.resetWidth(index)),
    const PopupMenuDivider(),
    _item(Icons.view_column_outlined, 'Columnas…', () => _openColumnsDialog<T>(context, view)),
    _item(Icons.restart_alt, 'Restablecer columnas', ctrl.reset),
  ]);
}

/// Cabecera "#": menú de la rejilla (fila de filtros, columnas, vistas…)
class _NumberHeader<T> extends StatelessWidget {
  const _NumberHeader({
    required this.view,
    required this.filterRowVisible,
    required this.hasText,
    this.onToggleFilterRow,
  });

  final _GridView<T> view;
  final bool filterRowVisible;

  /// Hay textos de filtro activos (aunque la fila esté oculta)
  final bool hasText;

  /// null = la rejilla no admite fila de filtros
  final VoidCallback? onToggleFilterRow;

  @override
  Widget build(BuildContext context) {
    final bool customizable = view.grid.customizable;
    if (onToggleFilterRow == null && !customizable) {
      return const Text('#', style: _headerStyle);
    }
    final Color color = filterRowVisible || hasText ? AppColors.primary : AppColors.gray500;
    return Tooltip(
      message: customizable
          ? 'Opciones: filtros, columnas, vistas…'
          : 'Mostrar u ocultar fila de filtros (Ctrl+Shift+F)',
      child: InkWell(
        onTap: () {
          if (!customizable) {
            onToggleFilterRow?.call();
            return;
          }
          final RenderBox box = context.findRenderObject()! as RenderBox;
          _showMenuAt(
            context,
            box.localToGlobal(Offset(0, box.size.height)),
            _gridMenuItems<T>(context, view, filterRowVisible: filterRowVisible, onToggleFilterRow: onToggleFilterRow),
          );
        },
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (view.grid.showRowNumbers)
                const Flexible(
                  child: Text('#', style: _headerStyle, overflow: TextOverflow.clip),
                ),
              Icon(
                customizable ? Icons.tune : (filterRowVisible ? Icons.filter_list : Icons.filter_list_off),
                size: 14,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
