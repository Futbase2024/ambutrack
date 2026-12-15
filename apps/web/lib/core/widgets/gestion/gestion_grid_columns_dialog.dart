import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_column.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_layout.dart';
import 'package:material_ui/material_ui.dart';

export 'gestion_grid_views_dialogs.dart';

/// Diálogo "Columnas": orden (arrastrando), visibles, fijadas a la
/// izquierda y densidad de filas. Devuelve la nueva configuración o null.
Future<GestionGridLayout?> showGestionGridColumnsDialog<T>({
  required BuildContext context,
  required List<GestionColumn<T>> columns,
  required GestionGridLayout layout,
}) {
  return showDialog<GestionGridLayout>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ColumnsDialog<T>(columns: columns, layout: layout),
  );
}

class _ColumnsDialog<T> extends StatefulWidget {
  const _ColumnsDialog({required this.columns, required this.layout});

  final List<GestionColumn<T>> columns;
  final GestionGridLayout layout;

  @override
  State<_ColumnsDialog<T>> createState() => _ColumnsDialogState<T>();
}

class _ColumnsDialogState<T> extends State<_ColumnsDialog<T>> {
  late List<int> _order = widget.layout.orderedIndexes(widget.columns);
  late Set<String> _hidden = <String>{
    for (final GestionColumn<T> c in widget.columns)
      if (widget.layout.isHidden(c)) c.label,
  };
  late int _pinned = widget.layout.pinned;
  late GestionGridDensity? _density = widget.layout.density;
  late Map<String, double> _widths = widget.layout.widths;

  String _label(int i) => widget.columns[i].label;

  int get _visibles => _order.where((int i) => !_hidden.contains(_label(i))).length;

  void _reset() {
    setState(() {
      _order = List<int>.generate(widget.columns.length, (int i) => i);
      _hidden = <String>{
        for (final GestionColumn<T> c in widget.columns)
          if (c.hiddenByDefault) c.label,
      };
      _pinned = 0;
      _density = null;
      _widths = const <String, double>{};
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      GestionGridLayout(
        order: <String>[for (final int i in _order) _label(i)],
        hidden: <String>{
          for (final GestionColumn<T> c in widget.columns)
            if (_hidden.contains(c.label) && !c.hiddenByDefault) c.label,
        },
        // Opcionales que el usuario ha decidido ver
        shown: <String>{
          for (final GestionColumn<T> c in widget.columns)
            if (c.hiddenByDefault && !_hidden.contains(c.label)) c.label,
        },
        widths: _widths,
        pinned: _pinned.clamp(0, _visibles),
        density: _density,
      ),
    );
  }

  /// Posición entre las visibles (para saber si queda fijada)
  int _visiblePos(int index) => _order.where((int i) => !_hidden.contains(_label(i))).toList().indexOf(index);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440, maxHeight: 640),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const GestionDialogTitle(
                  icon: Icons.view_column_outlined,
                  title: 'Columnas',
                  subtitle: 'Arrastra para ordenar · marca las que quieres ver. Se guarda en tu usuario.',
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.gray200),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ReorderableListView.builder(
                      shrinkWrap: true,
                      buildDefaultDragHandles: false,
                      itemCount: _order.length,
                      onReorderItem: (int from, int to) => setState(() => _order.insert(to, _order.removeAt(from))),
                      itemBuilder: (BuildContext context, int pos) {
                        final int i = _order[pos];
                        final bool visible = !_hidden.contains(_label(i));
                        final int vpos = _visiblePos(i);
                        return _ColumnTile(
                          key: ValueKey<int>(i),
                          position: pos,
                          label: _label(i),
                          visible: visible,
                          pinned: visible && vpos >= 0 && vpos < _pinned,
                          canHide: !visible || _visibles > 1,
                          onVisible: (bool v) => setState(() => v ? _hidden.remove(_label(i)) : _hidden.add(_label(i))),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _PinnedStepper(
                  value: _pinned.clamp(0, _visibles),
                  max: _visibles,
                  onChanged: (int v) => setState(() => _pinned = v),
                ),
                const SizedBox(height: 8),
                _DensitySelector(value: _density, onChanged: (GestionGridDensity? d) => setState(() => _density = d)),
                const SizedBox(height: 8),
                // Si no caben en una línea, los botones bajan a la siguiente
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 8,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: <Widget>[
                    TextButton.icon(
                      onPressed: _reset,
                      icon: const Icon(Icons.restart_alt, size: 16),
                      label: const Text('Restablecer'),
                    ),
                    TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
                    FilledButton.icon(
                      onPressed: _apply,
                      icon: const Icon(Icons.save, size: 16),
                      label: const Text('Aplicar'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cabecera de los diálogos de la rejilla: icono en círculo, título y explicación
class GestionDialogTitle extends StatelessWidget {
  const GestionDialogTitle({required this.icon, required this.title, required this.subtitle, super.key});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.gray900),
              ),
              Text(subtitle, style: const TextStyle(fontSize: 12.5, color: AppColors.gray600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _ColumnTile extends StatelessWidget {
  const _ColumnTile({
    required this.position,
    required this.label,
    required this.visible,
    required this.pinned,
    required this.canHide,
    required this.onVisible,
    super.key,
  });

  final int position;
  final String label;
  final bool visible;
  final bool pinned;
  final bool canHide;
  final ValueChanged<bool> onVisible;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: pinned ? AppColors.primarySurface : Colors.white,
      child: SizedBox(
        height: 38,
        child: Row(
          children: <Widget>[
            ReorderableDragStartListener(
              index: position,
              child: const MouseRegion(
                cursor: SystemMouseCursors.grab,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.drag_indicator, size: 18, color: AppColors.gray400),
                ),
              ),
            ),
            Checkbox(
              value: visible,
              visualDensity: VisualDensity.compact,
              onChanged: canHide ? (bool? v) => onVisible(v ?? false) : null,
            ),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 13, color: visible ? AppColors.gray900 : AppColors.gray400),
              ),
            ),
            if (pinned)
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Tooltip(
                  message: 'Fijada a la izquierda',
                  child: Icon(Icons.push_pin, size: 15, color: AppColors.primary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Fijar a la izquierda: − n +"
class _PinnedStepper extends StatelessWidget {
  const _PinnedStepper({required this.value, required this.max, required this.onChanged});

  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.push_pin_outlined, size: 16, color: AppColors.gray600),
        const SizedBox(width: 8),
        const Expanded(
          child: Text('Columnas fijadas a la izquierda', style: TextStyle(fontSize: 13, color: AppColors.gray900)),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline, size: 20),
        ),
        SizedBox(
          width: 24,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline, size: 20),
        ),
      ],
    );
  }
}

/// Densidad de filas: la de la pantalla (por defecto) o una elegida
class _DensitySelector extends StatelessWidget {
  const _DensitySelector({required this.value, required this.onChanged});

  final GestionGridDensity? value;
  final ValueChanged<GestionGridDensity?> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, GestionGridDensity? d) => ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: value == d,
      // En una sola línea: sin marca de selección y sin margen de toque extra
      showCheckmark: false,
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      selectedColor: AppColors.primarySurface,
      onSelected: (_) => onChanged(d),
    );
    return Row(
      children: <Widget>[
        const Text('Filas', style: TextStyle(fontSize: 13, color: AppColors.gray900)),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: <Widget>[
              chip('Por defecto', null),
              for (final GestionGridDensity d in GestionGridDensity.values) chip(d.label, d),
            ],
          ),
        ),
      ],
    );
  }
}
