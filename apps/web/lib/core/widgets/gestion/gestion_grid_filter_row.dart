part of 'gestion_grid.dart';

const double _kFilterRowHeight = 32;

/// Fila de filtros bajo la cabecera: un buscador (o desplegable) por columna
class _GridFilterRow<T> extends StatelessWidget {
  const _GridFilterRow({required this.view, required this.onToFirstRow});

  final _GridView<T> view;

  /// ↓ desde un filtro: ir a la primera fila de la rejilla
  final VoidCallback onToFirstRow;

  GestionGrid<T> get grid => view.grid;

  void _set(GestionColumnFilters f) => grid.onFiltersChanged?.call(f);

  Widget _control(_Col<T> col) {
    final GestionColumn<T> c = col.column;
    final int i = col.index;
    if (!c.filterable) {
      return const SizedBox.shrink();
    }
    if (c.filterKind == GestionFilterKind.lista) {
      return _FilterListCell<T>(grid: grid, index: i);
    }
    return _FilterTextCell(
      label: c.label,
      value: grid.filters.textOf(i),
      onChanged: (String t) => _set(grid.filters.withText(i, t)),
      onDown: onToFirstRow,
    );
  }

  List<Widget> _cells({required bool pinned}) => <Widget>[
    for (final _Col<T> c in view.cols)
      if (c.pinned == pinned) _GridCell(flex: c.column.flex, width: c.width, child: _control(c)),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _kFilterRowHeight,
      decoration: const BoxDecoration(
        color: AppColors.gray50,
        border: Border(bottom: BorderSide(color: AppColors.gray300)),
      ),
      child: _PinnedRow<T>(
        view: view,
        background: AppColors.gray50,
        leading: <Widget>[
          _GridCell(
            width: grid.numberWidth,
            alignment: Alignment.center,
            padding: grid.showRowNumbers ? const EdgeInsets.symmetric(horizontal: 8) : EdgeInsets.zero,
            child: _FilterLead(active: !grid.filters.isEmpty, onClear: () => _set(const GestionColumnFilters())),
          ),
          if (grid.showChecks) const _GridCell(width: _kCheckWidth, child: SizedBox.shrink()),
          ..._cells(pinned: true),
        ],
        rest: _cells(pinned: false),
      ),
    );
  }
}

/// Celda "#": lupa, o botón para quitar todos los filtros de columna
class _FilterLead extends StatelessWidget {
  const _FilterLead({required this.active, required this.onClear});

  final bool active;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (!active) {
      return const Icon(Icons.search, size: 15, color: AppColors.gray400);
    }
    return Tooltip(
      message: 'Quitar filtros de columna',
      child: InkWell(
        onTap: onClear,
        borderRadius: BorderRadius.circular(4),
        child: const Padding(
          padding: EdgeInsets.all(2),
          child: Icon(Icons.filter_alt_off_outlined, size: 16, color: AppColors.primary),
        ),
      ),
    );
  }
}

/// Buscador de una columna (filtra al dejar de escribir 250 ms)
class _FilterTextCell extends StatefulWidget {
  const _FilterTextCell({required this.label, required this.value, required this.onChanged, required this.onDown});

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback onDown;

  @override
  State<_FilterTextCell> createState() => _FilterTextCellState();
}

class _FilterTextCellState extends State<_FilterTextCell> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);
  Timer? _debounce;

  @override
  void didUpdateWidget(_FilterTextCell old) {
    super.didUpdateWidget(old);
    // Cambio externo (p. ej. "Limpiar"): reflejarlo si no hay escritura pendiente
    final bool pendiente = _debounce?.isActive ?? false;
    if (!pendiente && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    setState(() {}); // ✕ de borrar
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => widget.onChanged(text));
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() {});
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final bool hasText = _controller.text.isNotEmpty;
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): _clear,
        const SingleActivator(LogicalKeyboardKey.arrowDown): widget.onDown,
      },
      child: Tooltip(
        message: 'Filtrar ${widget.label}: texto, >30, 20-40, 01/11-15/11…',
        waitDuration: const Duration(milliseconds: 900),
        child: SizedBox(
          height: 24,
          child: TextField(
            controller: _controller,
            onChanged: _onChanged,
            style: const TextStyle(fontSize: 12, color: AppColors.gray900),
            cursorHeight: 14,
            decoration: _filterDecoration(
              active: hasText,
              suffix: hasText
                  ? InkWell(
                      onTap: _clear,
                      child: const Icon(Icons.close, size: 13, color: AppColors.gray500),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Desplegable de valores de una columna (usa el mismo filtro que el embudo)
class _FilterListCell<T> extends StatelessWidget {
  const _FilterListCell({required this.grid, required this.index});

  final GestionGrid<T> grid;
  final int index;

  static const String _todos = '\u0000todos';

  @override
  Widget build(BuildContext context) {
    final Set<String>? sel = grid.filters.of(index);
    final String texto = sel == null ? 'Todos' : (sel.length == 1 ? sel.first : '${sel.length} seleccionados');
    return PopupMenuButton<String>(
      tooltip: 'Filtrar ${grid.columns[index].label}',
      position: PopupMenuPosition.under,
      onSelected: (String v) =>
          grid.onFiltersChanged?.call(grid.filters.withColumn(index, v == _todos ? null : <String>{v})),
      itemBuilder: (BuildContext context) {
        final List<T> base = grid.filters.apply(grid.filterSource ?? grid.rows, grid.columns, except: index);
        return <PopupMenuEntry<String>>[
          const PopupMenuItem<String>(value: _todos, height: 32, child: Text('Todos')),
          for (final String v in GestionColumnFilters.distinct(base, grid.columns[index]))
            PopupMenuItem<String>(value: v, height: 32, child: Text(v)),
        ];
      },
      child: SizedBox(
        height: 24,
        child: InputDecorator(
          decoration: _filterDecoration(
            active: sel != null,
            suffix: const Icon(Icons.expand_more, size: 14, color: AppColors.gray500),
          ),
          child: Text(
            texto,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: sel == null ? AppColors.gray500 : AppColors.gray900),
          ),
        ),
      ),
    );
  }
}

/// Estilo compacto de los controles de la fila de filtros
InputDecoration _filterDecoration({required bool active, Widget? suffix}) {
  OutlineInputBorder border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(4),
    borderSide: BorderSide(color: c, width: 0.8),
  );
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: active ? AppColors.primary.withValues(alpha: 0.06) : Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
    suffixIcon: suffix,
    suffixIconConstraints: const BoxConstraints(minWidth: 20, minHeight: 20),
    enabledBorder: border(active ? AppColors.primary : AppColors.gray300),
    focusedBorder: border(AppColors.primary),
    border: border(AppColors.gray300),
  );
}
