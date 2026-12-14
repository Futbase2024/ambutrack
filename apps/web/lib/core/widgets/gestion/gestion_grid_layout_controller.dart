part of 'gestion_grid.dart';

/// Columna ya colocada: índice original (el que usan filtros y orden),
/// ancho efectivo y si está fijada a la izquierda
class _Col<T> {
  const _Col({required this.index, required this.column, required this.width, required this.pinned});

  /// Índice en `GestionGrid.columns`
  final int index;
  final GestionColumn<T> column;

  /// Ancho fijo (null = flexible)
  final double? width;
  final bool pinned;

  double get minWidth => width ?? column.requiredWidth;
}

/// Lo que necesitan cabecera, fila de filtros y filas para pintarse
class _GridView<T> {
  const _GridView({
    required this.grid,
    required this.cols,
    required this.density,
    required this.controller,
    required this.hScroll,
    required this.viewportWidth,
    required this.gridWidth,
  });

  final GestionGrid<T> grid;
  final List<_Col<T>> cols;
  final GestionGridDensity density;
  final _LayoutController<T> controller;

  double get rowHeight => density.rowHeight;

  /// Margen horizontal de las celdas según la densidad
  EdgeInsets get cellPadding => EdgeInsets.symmetric(horizontal: density.cellPadding);

  /// Desplazamiento horizontal (null = la rejilla cabe y no se desplaza)
  final ScrollController? hScroll;

  /// Ancho visible y ancho total de la rejilla
  final double viewportWidth;
  final double gridWidth;

  bool get scrolls => hScroll != null;

  /// Ancho de lo que no se desplaza: nº de fila, casillas y columnas fijadas
  double get leadingWidth => cols
      .where((_Col<T> c) => c.pinned)
      .fold<double>(grid.numberWidth + (grid.showChecks ? _kCheckWidth : 0), (double s, _Col<T> c) => s + c.minWidth);

  /// Desplazamiento horizontal actual
  double get offset {
    // No se usa `h.offset`: durante el frame en que se recrea la zona
    // desplazable puede haber dos posiciones a la vez y `offset` lanza una aserción
    final ScrollController? h = hScroll;
    return h == null || !h.hasClients ? 0 : h.positions.last.pixels;
  }
}

/// Carga, aplica y guarda la configuración de columnas del usuario
class _LayoutController<T> extends ChangeNotifier {
  _LayoutController(this._widget);

  final GestionGrid<T> Function() _widget;

  GestionGridPrefs _prefs = const GestionGridPrefs();
  String? _key;

  GestionGrid<T> get grid => _widget();
  List<GestionColumn<T>> get columns => grid.columns;
  GestionGridLayout get layout => grid.customizable ? _prefs.layout : const GestionGridLayout();
  List<GestionGridView> get views => _prefs.views;

  Future<void> load() async {
    if (!grid.customizable) {
      return;
    }
    final String key = _key = grid.effectiveLayoutKey;
    final Map<String, dynamic>? cached = PreferenciasRejillaStore.instance.cached(key);
    if (cached != null) {
      _prefs = GestionGridPrefs.fromJson(cached);
      notifyListeners();
      return;
    }
    final Map<String, dynamic>? json = await PreferenciasRejillaStore.instance.load(key);
    if (json != null && _key == key) {
      _prefs = GestionGridPrefs.fromJson(json);
      notifyListeners();
    }
  }

  void _save(GestionGridPrefs prefs) {
    _prefs = prefs;
    notifyListeners();
    PreferenciasRejillaStore.instance.save(grid.effectiveLayoutKey, prefs.toJson());
  }

  void update(GestionGridLayout layout) => _save(_prefs.copyWith(layout: layout));

  /// Columnas visibles colocadas. Si la rejilla no cabe ([fits] false), todas
  /// toman su ancho mínimo (así el desplazamiento horizontal es exacto).
  List<_Col<T>> resolve({required bool fits}) {
    final GestionGridLayout l = layout;
    final List<int> visibles = l.visibleIndexes(columns);
    return <_Col<T>>[
      for (int pos = 0; pos < visibles.length; pos++) _resolveOne(visibles[pos], pinned: pos < l.pinned, fits: fits),
    ];
  }

  _Col<T> _resolveOne(int index, {required bool pinned, required bool fits}) {
    final GestionColumn<T> c = columns[index];
    final double? width = layout.widths[c.label] ?? c.width ?? (fits ? null : c.requiredWidth);
    return _Col<T>(index: index, column: c, width: width, pinned: pinned);
  }

  double minWidth(List<_Col<T>> cols) => cols.fold<double>(
    grid.numberWidth + (grid.showChecks ? _kCheckWidth : 0),
    (double sum, _Col<T> c) => sum + c.minWidth,
  );

  void move(int from, int? before) => update(layout.move(columns, from, before));

  void resize(int index, double width) => update(layout.withWidth(columns[index].label, width));

  void resetWidth(int index) => update(layout.withWidth(columns[index].label, null));

  void hide(int index) => update(layout.withHidden(columns[index].label, hide: true));

  /// Fija a la izquierda todas las columnas visibles hasta [index] incluida
  void pinUpTo(int index) {
    final int pos = layout.visibleIndexes(columns).indexOf(index);
    update(layout.copyWith(pinned: pos + 1));
  }

  void unpin() => update(layout.copyWith(pinned: 0));

  void setDensity(GestionGridDensity density) =>
      update(layout.withDensity(density == grid.defaultDensity ? null : density));

  void reset() => update(const GestionGridLayout());

  /// Ancho justo para el contenido de la columna (doble clic en el borde)
  void autofit(int index) {
    final GestionColumn<T> c = columns[index];
    final String Function(T)? texto =
        c.filterValue ?? (c.exportValue == null ? null : (T t) => '${c.exportValue!(t) ?? ''}');
    double max = _textWidth(c.label.toUpperCase(), _headerStyle) + (c.filterable ? 40 : 22);
    if (texto != null) {
      for (final T row in grid.rows.take(500)) {
        final double w = _textWidth(texto(row), const TextStyle(fontSize: 13, fontWeight: FontWeight.w600));
        if (w > max) {
          max = w;
        }
      }
    }
    resize(index, max + 20);
  }

  static double _textWidth(String text, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final double w = painter.width;
    painter.dispose();
    return w;
  }

  /// Guarda columnas + filtros + orden actuales con un nombre
  void saveView(String name) {
    _save(
      _prefs.withView(
        GestionGridView.capture<T>(
          name: name,
          layout: layout,
          columns: columns,
          filters: grid.filters,
          sort: grid.sort,
        ),
      ),
    );
  }

  void applyView(GestionGridView view) {
    update(view.layout);
    grid.onFiltersChanged?.call(view.filtersFor(columns));
    final GestionSort? sort = view.sortFor(columns);
    if (sort != null) {
      grid.onSort?.call(sort);
    }
  }

  void deleteView(String name) => _save(_prefs.withoutView(name));
}
