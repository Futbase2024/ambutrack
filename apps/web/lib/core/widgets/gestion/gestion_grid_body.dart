part of 'gestion_grid.dart';

/// Cabecera + fila de filtros + filas de la rejilla
class _GridBody<T> extends StatelessWidget {
  const _GridBody({
    required this.view,
    required this.scroll,
    required this.focusNode,
    required this.filterRow,
    required this.onToggleFilterRow,
    required this.onToFirstRow,
  });

  final _GridView<T> view;
  final ScrollController scroll;
  final FocusNode focusNode;
  final bool filterRow;
  final VoidCallback? onToggleFilterRow;
  final VoidCallback onToFirstRow;

  @override
  Widget build(BuildContext context) {
    final GestionGrid<T> grid = view.grid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _GridHeader<T>(view: view, filterRowVisible: filterRow, onToggleFilterRow: onToggleFilterRow),
        if (filterRow) _GridFilterRow<T>(view: view, onToFirstRow: onToFirstRow),
        Expanded(
          child: grid.rows.isEmpty
              ? _GridEmpty(message: grid.emptyMessage)
              : ListView.builder(
                  controller: scroll,
                  itemExtent: view.rowHeight,
                  itemCount: grid.rows.length,
                  itemBuilder: (BuildContext context, int i) {
                    final T item = grid.rows[i];
                    final String id = grid.rowId(item);
                    return _GridRow<T>(
                      view: view,
                      item: item,
                      number: grid.firstRowNumber + i,
                      striped: i.isOdd,
                      selected: id == grid.selectedId,
                      checked: grid.checkedIds?.contains(id),
                      onCheck: () => grid.toggleChecked(id),
                      onTap: () {
                        focusNode.requestFocus();
                        grid.onSelect(item);
                      },
                      onDoubleTap: grid.onActivate == null ? null : () => grid.onActivate!(item),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Fila de celdas en la que las primeras ([leading]: nº de fila, casillas y
/// columnas fijadas) no se desplazan en horizontal. [overlay] se pinta pegado
/// al borde derecho visible (botones de acción de la fila).
class _PinnedRow<T> extends StatelessWidget {
  const _PinnedRow({
    required this.view,
    required this.leading,
    required this.rest,
    required this.background,
    this.overlay,
  });

  final _GridView<T> view;
  final List<Widget> leading;
  final List<Widget> rest;
  final Color background;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final ScrollController? h = view.hScroll;
    final Widget? extra = overlay;
    if (h == null) {
      final Widget row = Row(children: <Widget>[...leading, ...rest]);
      if (extra == null) {
        return row;
      }
      return Stack(
        children: <Widget>[
          Positioned.fill(child: row),
          Positioned(right: 12, top: 0, bottom: 0, child: Center(child: extra)),
        ],
      );
    }
    final double leadingWidth = view.leadingWidth;
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: Row(
            children: <Widget>[
              SizedBox(width: leadingWidth),
              ...rest,
            ],
          ),
        ),
        AnimatedBuilder(
          animation: h,
          builder: (BuildContext context, Widget? child) =>
              Positioned(left: view.offset, top: 0, bottom: 0, width: leadingWidth, child: child!),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: background,
              border: const Border(right: BorderSide(color: AppColors.gray300)),
            ),
            child: Row(children: leading),
          ),
        ),
        if (extra != null)
          AnimatedBuilder(
            animation: h,
            builder: (BuildContext context, Widget? child) => Positioned(
              right: (view.gridWidth - view.offset - view.viewportWidth).clamp(0, double.infinity) + 12,
              top: 0,
              bottom: 0,
              child: child!,
            ),
            child: Center(child: extra),
          ),
      ],
    );
  }
}

/// Botones de acción de una fila (visibles al pasar el ratón)
class _RowActionsBox extends StatelessWidget {
  const _RowActionsBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.gray300),
        boxShadow: <BoxShadow>[
          BoxShadow(color: AppColors.gray900.withValues(alpha: 0.08), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: child),
    );
  }
}
