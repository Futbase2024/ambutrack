part of 'gestion_grid.dart';

class _GridRow<T> extends StatefulWidget {
  const _GridRow({
    required this.view,
    required this.item,
    required this.number,
    required this.striped,
    required this.selected,
    required this.onTap,
    required this.checked,
    required this.onCheck,
    this.onDoubleTap,
  });

  final _GridView<T> view;
  final T item;
  final int number;
  final bool striped;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onDoubleTap;

  /// null = sin columna de casillas
  final bool? checked;
  final VoidCallback onCheck;

  @override
  State<_GridRow<T>> createState() => _GridRowState<T>();
}

class _GridRowState<T> extends State<_GridRow<T>> {
  bool _hover = false;

  Widget _content(_Col<T> col) {
    final GestionGrid<T> grid = widget.view.grid;
    final GestionColumn<T> c = col.column;
    final T item = widget.item;
    if (grid.editing && c.editable) {
      return c.editCell!(item);
    }
    final Widget cell = c.filterValue == null
        ? c.cell(item)
        : _OverflowTooltip(text: c.filterValue!(item), child: c.cell(item));
    return c.onCellDoubleTap == null ? cell : _DoubleTapCell(onDoubleTap: () => c.onCellDoubleTap!(item), child: cell);
  }

  List<Widget> _cells({required bool pinned}) => <Widget>[
    for (final _Col<T> c in widget.view.cols)
      if (c.pinned == pinned)
        _GridCell(
          flex: c.column.flex,
          width: c.width,
          alignment: c.column.alignment,
          padding: widget.view.cellPadding,
          child: _content(c),
        ),
  ];

  @override
  Widget build(BuildContext context) {
    final GestionGrid<T> grid = widget.view.grid;
    final bool marcado = widget.checked ?? false;
    final Color base = widget.striped ? AppColors.gray50 : Colors.white;
    final Color? tint = grid.rowTint?.call(widget.item);
    final Color bg = widget.selected || marcado
        ? AppColors.primarySurface
        : tint == null
        ? base
        : Color.alphaBlend(tint, base);
    final Color accent = widget.selected ? AppColors.primary : grid.rowAccent?.call(widget.item) ?? Colors.transparent;
    final Widget Function(T)? actions = grid.rowActions;

    Widget row = Material(
      color: bg,
      child: InkWell(
        onTap: widget.onTap,
        onDoubleTap: widget.onDoubleTap,
        hoverColor: AppColors.gray100,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.gray200, width: 0.5)),
          ),
          child: DefaultTextStyle(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: widget.view.density.fontSize, color: AppColors.gray900),
            child: _PinnedRow<T>(
              view: widget.view,
              background: bg,
              leading: <Widget>[
                _RowNumber(
                  number: widget.number,
                  accent: accent,
                  width: grid.numberWidth,
                  visible: grid.showRowNumbers,
                ),
                if (widget.checked != null)
                  _GridCell(
                    width: _kCheckWidth,
                    alignment: Alignment.center,
                    child: _RowCheck(value: widget.checked, onTap: widget.onCheck),
                  ),
                ..._cells(pinned: true),
              ],
              rest: _cells(pinned: false),
              overlay: _hover && actions != null ? _RowActionsBox(child: actions(widget.item)) : null,
            ),
          ),
        ),
      ),
    );
    if (actions != null) {
      row = MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: row,
      );
    }
    final Object? data = grid.rowDragData?.call(widget.item);
    if (data == null) {
      return row;
    }
    return Draggable<Object>(
      data: data,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: _RowDragFeedback(label: grid.rowDragLabel?.call(widget.item) ?? 'Fila ${widget.number}'),
      childWhenDragging: Opacity(opacity: 0.5, child: row),
      child: row,
    );
  }
}

/// Nº de fila con el borde izquierdo de color (selección o aviso)
class _RowNumber extends StatelessWidget {
  const _RowNumber({required this.number, required this.accent, required this.width, required this.visible});

  final int number;
  final Color accent;
  final double width;

  /// false = solo la marca de color (sin el número)
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: accent, width: 3),
          right: const BorderSide(color: AppColors.gray200, width: 0.5),
        ),
      ),
      child: visible ? Text('$number', style: const TextStyle(fontSize: 11.5, color: AppColors.gray500)) : null,
    );
  }
}

/// Muestra el texto completo al pasar el ratón si no cabe en la celda
class _OverflowTooltip extends StatelessWidget {
  const _OverflowTooltip({required this.text, required this.child});

  final String text;
  final Widget child;

  /// Ancho medio aproximado de un carácter a 13px (mayúsculas)
  static const double _charWidth = 7.6;

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) {
      return child;
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool corta = text.length * _charWidth > constraints.maxWidth;
        if (!corta) {
          return child;
        }
        return Tooltip(message: text, waitDuration: const Duration(milliseconds: 500), child: child);
      },
    );
  }
}

/// Etiqueta que sigue al cursor al arrastrar una fila
class _RowDragFeedback extends StatelessWidget {
  const _RowDragFeedback({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(12, 8),
      child: Material(
        elevation: 6,
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.local_shipping_outlined, size: 16, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Celda con su propia acción de doble clic (gana a la de la fila)
class _DoubleTapCell extends StatelessWidget {
  const _DoubleTapCell({required this.onDoubleTap, required this.child});

  final VoidCallback onDoubleTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Doble clic para cambiar',
      waitDuration: const Duration(milliseconds: 800),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: onDoubleTap,
        child: SizedBox.expand(child: Align(child: child)),
      ),
    );
  }
}

class _GridEmpty extends StatelessWidget {
  const _GridEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return AppEstadoVacio(
      titulo: 'Sin registros que mostrar',
      mensaje: message == 'No hay registros' ? 'Prueba a cambiar la búsqueda o los filtros.' : message,
    );
  }
}
