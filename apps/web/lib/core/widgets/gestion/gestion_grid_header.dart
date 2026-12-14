part of 'gestion_grid.dart';

/// Cabecera: "#" (menú de la rejilla), casilla de todas y títulos de columna
class _GridHeader<T> extends StatelessWidget {
  const _GridHeader({required this.view, required this.filterRowVisible, this.onToggleFilterRow});

  final _GridView<T> view;
  final bool filterRowVisible;
  final VoidCallback? onToggleFilterRow;

  @override
  Widget build(BuildContext context) {
    final GestionGrid<T> grid = view.grid;
    final List<Widget> leading = <Widget>[
      _GridCell(
        width: grid.numberWidth,
        alignment: Alignment.center,
        padding: grid.showRowNumbers ? const EdgeInsets.symmetric(horizontal: 8) : EdgeInsets.zero,
        child: _NumberHeader<T>(
          view: view,
          filterRowVisible: filterRowVisible,
          hasText: grid.filters.texts.isNotEmpty,
          onToggleFilterRow: onToggleFilterRow,
        ),
      ),
      if (grid.showChecks)
        _GridCell(
          width: _kCheckWidth,
          alignment: Alignment.center,
          child: _RowCheck(value: grid.allCheckedState, onTap: grid.toggleAllChecked),
        ),
    ];
    List<Widget> cells({required bool pinned}) => <Widget>[
      for (final _Col<T> c in view.cols)
        if (c.pinned == pinned) _HeaderCell<T>(view: view, col: c),
    ];
    return Container(
      height: view.density.headerHeight,
      decoration: const BoxDecoration(
        color: AppColors.tableHeaderBg,
        border: Border(bottom: BorderSide(color: AppColors.gray300)),
      ),
      child: _PinnedRow<T>(
        view: view,
        background: AppColors.tableHeaderBg,
        leading: <Widget>[...leading, ...cells(pinned: true)],
        rest: cells(pinned: false),
      ),
    );
  }
}

/// Título de una columna: ordenar (clic), filtrar (embudo), mover
/// (arrastrar), cambiar ancho (borde derecho) y menú (clic derecho)
class _HeaderCell<T> extends StatelessWidget {
  const _HeaderCell({required this.view, required this.col});

  final _GridView<T> view;
  final _Col<T> col;

  Future<void> _openFilter(BuildContext cellContext) async {
    final GestionGrid<T> grid = view.grid;
    final RenderBox box = cellContext.findRenderObject()! as RenderBox;
    final Rect anchor = box.localToGlobal(Offset.zero) & box.size;
    // Valores posibles según el resto de filtros (como en Excel)
    final List<T> base = grid.filters.apply(grid.filterSource ?? grid.rows, grid.columns, except: col.index);
    final GestionColumnFilterResult? result = await showGestionColumnFilterMenu(
      context: cellContext,
      anchor: anchor,
      title: col.column.label,
      options: GestionColumnFilters.distinct(base, col.column),
      selected: grid.filters.of(col.index),
    );
    if (result != null) {
      grid.onFiltersChanged?.call(grid.filters.withColumn(col.index, result.accepted));
    }
  }

  @override
  Widget build(BuildContext context) {
    final GestionGrid<T> grid = view.grid;
    final GestionColumn<T> c = col.column;
    final int i = col.index;
    final Widget label = _HeaderLabel(
      label: c.label,
      sortable: c.sortable && grid.onSort != null,
      active: grid.sort.columnIndex == i,
      ascending: grid.sort.ascending,
      onTap: () => grid.onSort?.call(grid.sort.toggle(i)),
      filterable: c.filterable && grid.onFiltersChanged != null,
      filtered: grid.filters.isActive(i),
      onFilter: _openFilter,
      alignment: c.alignment,
      icon: c.headerIcon,
      iconOnly: c.headerIconOnly,
      title: c.shortLabel,
    );
    final Widget cell = _GridCell(
      flex: c.flex,
      width: col.width,
      alignment: c.alignment,
      padding: view.cellPadding,
      child: label,
    );
    if (!grid.customizable) {
      return cell;
    }
    return _GridCell(
      flex: c.flex,
      width: col.width,
      padding: EdgeInsets.zero,
      child: GestureDetector(
        onSecondaryTapDown: (TapDownDetails d) => _showHeaderMenu<T>(context, view, i, d.globalPosition),
        child: _ColumnDropTarget<T>(
          view: view,
          index: i,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Draggable<_ColumnDrag>(
                  data: _ColumnDrag(i, view.grid.effectiveLayoutKey),
                  axis: Axis.horizontal,
                  feedback: _ColumnDragFeedback(label: c.label),
                  childWhenDragging: Opacity(
                    opacity: 0.35,
                    child: _HeaderPadding(alignment: c.alignment, padding: view.cellPadding, child: label),
                  ),
                  child: _HeaderPadding(alignment: c.alignment, padding: view.cellPadding, child: label),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: _ResizeHandle<T>(view: view, col: col),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dato que se arrastra al mover una columna (solo vale en su rejilla)
class _ColumnDrag {
  const _ColumnDrag(this.index, this.gridKey);

  final int index;
  final String gridKey;
}

class _HeaderPadding extends StatelessWidget {
  const _HeaderPadding({required this.alignment, required this.padding, required this.child});

  final Alignment alignment;

  /// Margen de las celdas (según la densidad); a la derecha, 2px más para el borde
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignment,
      padding: EdgeInsets.only(left: padding.left, right: padding.right + 2),
      child: child,
    );
  }
}

/// Suelta una columna arrastrada delante de esta (marca azul a la izquierda)
class _ColumnDropTarget<T> extends StatelessWidget {
  const _ColumnDropTarget({required this.view, required this.index, required this.child});

  final _GridView<T> view;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DragTarget<_ColumnDrag>(
      onWillAcceptWithDetails: (DragTargetDetails<_ColumnDrag> d) =>
          d.data.gridKey == view.grid.effectiveLayoutKey && d.data.index != index,
      onAcceptWithDetails: (DragTargetDetails<_ColumnDrag> d) => view.controller.move(d.data.index, index),
      builder: (BuildContext context, List<_ColumnDrag?> candidates, List<dynamic> rejected) {
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: candidates.isEmpty ? null : const Border(left: BorderSide(color: AppColors.primary, width: 3)),
          ),
          child: child,
        );
      },
    );
  }
}

/// Etiqueta que sigue al cursor al mover una columna
class _ColumnDragFeedback extends StatelessWidget {
  const _ColumnDragFeedback({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.drag_indicator, size: 14, color: Colors.white),
            const SizedBox(width: 4),
            Text(label.toUpperCase(), style: _headerStyle.copyWith(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

/// Borde derecho de la cabecera: arrastrar cambia el ancho, doble clic lo ajusta
class _ResizeHandle<T> extends StatefulWidget {
  const _ResizeHandle({required this.view, required this.col});

  final _GridView<T> view;
  final _Col<T> col;

  @override
  State<_ResizeHandle<T>> createState() => _ResizeHandleState<T>();
}

class _ResizeHandleState<T> extends State<_ResizeHandle<T>> {
  double? _start;
  double _dx = 0;
  bool _hover = false;

  double _currentWidth() {
    final RenderBox? box = context.findAncestorRenderObjectOfType<RenderBox>();
    return box?.size.width ?? widget.col.minWidth;
  }

  @override
  Widget build(BuildContext context) {
    final bool activo = _hover || _start != null;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Tooltip(
        message: 'Arrastra para cambiar el ancho · doble clic: ajustar al contenido',
        waitDuration: const Duration(milliseconds: 900),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: () => widget.view.controller.autofit(widget.col.index),
          onHorizontalDragStart: (_) => setState(() {
            _start = _currentWidth();
            _dx = 0;
          }),
          onHorizontalDragUpdate: (DragUpdateDetails d) {
            _dx += d.delta.dx;
            widget.view.controller.resize(widget.col.index, _start! + _dx);
          },
          onHorizontalDragEnd: (_) => setState(() => _start = null),
          child: SizedBox(
            width: 7,
            child: Center(child: Container(width: 2, color: activo ? AppColors.primary : Colors.transparent)),
          ),
        ),
      ),
    );
  }
}
