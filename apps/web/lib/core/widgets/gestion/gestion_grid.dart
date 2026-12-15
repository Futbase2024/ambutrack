import 'dart:async';

import 'package:ambutrack_web/core/preferencias_rejilla/preferencias_rejilla_store.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/estados/app_estados.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_column_filter_menu.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_column_filters.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_column.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_columns_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_layout.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'gestion_column_filters.dart';
export 'gestion_grid_column.dart';
export 'gestion_grid_layout.dart';

part 'gestion_grid_body.dart';
part 'gestion_grid_cells.dart';
part 'gestion_grid_checks.dart';
part 'gestion_grid_filter_row.dart';
part 'gestion_grid_header.dart';
part 'gestion_grid_header_label.dart';
part 'gestion_grid_layout_controller.dart';
part 'gestion_grid_menu.dart';
part 'gestion_grid_parts.dart';

const double _kNumberWidth = 44;

/// Columna "#" sin número de fila (solo el menú y la marca de color)
const double _kNarrowNumberWidth = 26;
const double _kCheckWidth = 36;

/// Grosor de las barras de desplazamiento (fáciles de coger con el ratón)
const double _kScrollbarThickness = 10;

/// Rejilla densa estilo programa de gestión.
///
/// - Filas de 32px (26px compactas, 28px "tráfico") con líneas de rejilla y filas alternas
/// - Selección de fila (clic), activación (doble clic / Intro), flechas ↑ ↓
/// - Cabeceras ordenables y filtro estilo Excel por columna
/// - Fila de buscadores bajo la cabecera (Ctrl+Shift+F)
/// - Marcado de varias filas con casillas ([checkedIds] + [onCheckedChanged])
/// - Modo edición: las columnas con `editCell` se editan en la propia celda
/// - **Columnas a medida de cada usuario** (se guardan en Supabase por usuario):
///   arrastrar cabeceras para reordenar, arrastrar el borde para cambiar el
///   ancho (doble clic: ajustar al contenido), ocultar, fijar a la izquierda,
///   filas compactas y vistas guardadas (botón "#" o clic derecho en cabecera)
class GestionGrid<T> extends StatefulWidget {
  const GestionGrid({
    required this.columns,
    required this.rows,
    required this.rowId,
    required this.onSelect,
    this.selectedId,
    this.onActivate,
    this.sort = const GestionSort(),
    this.onSort,
    this.firstRowNumber = 1,
    this.emptyMessage = 'No hay registros',
    this.filters = const GestionColumnFilters(),
    this.onFiltersChanged,
    this.filterSource,
    this.checkedIds,
    this.onCheckedChanged,
    this.editing = false,
    this.layoutKey,
    this.customizable = true,
    this.rowAccent,
    this.rowActions,
    this.rowDragData,
    this.rowDragLabel,
    this.onRowKey,
    this.defaultDensity = GestionGridDensity.normal,
    this.showRowNumbers = true,
    this.rowTint,
    this.filterRowByDefault = true,
    super.key,
  });

  final List<GestionColumn<T>> columns;
  final List<T> rows;
  final String Function(T item) rowId;
  final String? selectedId;
  final ValueChanged<T> onSelect;
  final ValueChanged<T>? onActivate;
  final GestionSort sort;
  final ValueChanged<GestionSort>? onSort;

  /// Número de la primera fila (para paginación)
  final int firstRowNumber;
  final String emptyMessage;

  /// Filtros por columna activos (se aplican fuera; aquí solo se pintan)
  final GestionColumnFilters filters;

  /// Si no es null, las columnas con `filterValue` muestran el embudo
  final ValueChanged<GestionColumnFilters>? onFiltersChanged;

  /// Filas de las que salen los valores del filtro (por defecto, [rows]).
  /// Conviene pasar todas las filas sin paginar ni filtrar por columnas.
  final List<T>? filterSource;

  /// Filas marcadas. Si no es null, se muestra la columna de casillas.
  final Set<String>? checkedIds;
  final ValueChanged<Set<String>>? onCheckedChanged;

  /// Modo edición: las columnas con `editCell` muestran su editor
  final bool editing;

  /// Identificador con el que se guardan las preferencias de columnas del
  /// usuario. Por defecto se deriva de los títulos de las columnas.
  final String? layoutKey;

  /// Permite al usuario reordenar, redimensionar, ocultar y fijar columnas
  final bool customizable;

  /// Color del borde izquierdo de una fila (p. ej. urgencia). null = sin borde.
  final Color? Function(T item)? rowAccent;

  /// Botones que aparecen al pasar el ratón por una fila, pegados al borde
  /// derecho visible de la rejilla
  final Widget Function(T item)? rowActions;

  /// Si no es null, las filas se pueden arrastrar (el dato lo recibe un
  /// `DragTarget`). Devuelve null para que una fila no sea arrastrable.
  final Object? Function(T item)? rowDragData;

  /// Texto que acompaña al cursor mientras se arrastra una fila
  final String Function(T item)? rowDragLabel;

  /// Teclas propias de la pantalla sobre la fila seleccionada (p. ej. `A`
  /// asignar). Solo llegan con el foco en la rejilla, nunca mientras se
  /// escribe en un filtro. Devuelve true si la tecla se ha usado.
  final bool Function(LogicalKeyboardKey key, T row)? onRowKey;

  /// Densidad de filas si el usuario no ha elegido otra
  final GestionGridDensity defaultDensity;

  /// Muestra el nº de cada fila. Si es false, la columna "#" se estrecha y
  /// solo conserva el menú de la rejilla y la marca de color de la fila.
  final bool showRowNumbers;

  /// Color de fondo de toda la fila (p. ej. según su estado). Conviene un
  /// color suave (alpha 0.06–0.12): se mezcla con el fondo de la fila.
  final Color? Function(T item)? rowTint;

  /// La fila de buscadores bajo la cabecera empieza visible (el usuario
  /// puede cambiarlo y se recuerda)
  final bool filterRowByDefault;

  double get numberWidth => showRowNumbers ? _kNumberWidth : _kNarrowNumberWidth;

  bool get showChecks => checkedIds != null;

  String get effectiveLayoutKey => layoutKey ?? 'grid:${columns.map((GestionColumn<T> c) => c.label).join('|')}';

  @override
  State<GestionGrid<T>> createState() => _GestionGridState<T>();
}

class _GestionGridState<T> extends State<GestionGrid<T>> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'GestionGrid');
  final ScrollController _scroll = ScrollController();
  final ScrollController _hScroll = ScrollController();

  late final _LayoutController<T> _layout = _LayoutController<T>(() => widget);

  /// Fila de buscadores por columna visible
  late bool _filterRow = widget.filterRowByDefault;

  bool get _canFilterRow => widget.onFiltersChanged != null && widget.columns.any((GestionColumn<T> c) => c.filterable);

  /// Preferencia por pantalla (identificada por sus columnas)
  String get _prefsKey => 'gestion_fila_filtros:${widget.columns.map((GestionColumn<T> c) => c.label).join('|')}';

  GestionGridDensity get _density => _layout.layout.density ?? widget.defaultDensity;

  double get _rowHeight => _density.rowHeight;

  @override
  void initState() {
    super.initState();
    _loadFilterRowPref();
    _layout.addListener(_onLayoutChanged);
    unawaited(_layout.load());
  }

  void _onLayoutChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadFilterRowPref() async {
    if (!_canFilterRow) {
      return;
    }
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final bool? visible = prefs.getBool(_prefsKey);
    if (visible != null && mounted) {
      setState(() => _filterRow = visible);
    }
  }

  void _toggleFilterRow() {
    if (!_canFilterRow) {
      return;
    }
    setState(() => _filterRow = !_filterRow);
    unawaited(SharedPreferences.getInstance().then((SharedPreferences p) => p.setBool(_prefsKey, _filterRow)));
  }

  /// ↓ desde la fila de filtros: foco en la rejilla y primera fila seleccionada
  void _toFirstRow() {
    _focusNode.requestFocus();
    if (widget.rows.isNotEmpty) {
      _moveTo(0);
    }
  }

  @override
  void dispose() {
    _layout
      ..removeListener(_onLayoutChanged)
      ..dispose();
    _focusNode.dispose();
    _scroll.dispose();
    _hScroll.dispose();
    super.dispose();
  }

  int get _selectedIndex =>
      widget.selectedId == null ? -1 : widget.rows.indexWhere((T r) => widget.rowId(r) == widget.selectedId);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || widget.rows.isEmpty) {
      return KeyEventResult.ignored;
    }
    final int current = _selectedIndex;
    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      _moveTo((current + 1).clamp(0, widget.rows.length - 1));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _moveTo((current - 1).clamp(0, widget.rows.length - 1));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter && current >= 0) {
      widget.onActivate?.call(widget.rows[current]);
      return KeyEventResult.handled;
    }
    // Teclas de la pantalla (solo con el foco en la rejilla, no en un filtro)
    final bool Function(LogicalKeyboardKey, T)? rowKey = widget.onRowKey;
    if (rowKey != null && current >= 0 && node.hasPrimaryFocus && rowKey(key, widget.rows[current])) {
      return KeyEventResult.handled;
    }
    // Espacio: marca/desmarca la fila seleccionada
    if (key == LogicalKeyboardKey.space && current >= 0 && widget.showChecks) {
      widget.toggleChecked(widget.rowId(widget.rows[current]));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _moveTo(int index) {
    widget.onSelect(widget.rows[index]);
    // Una sola posición: durante una recreación puede haber dos un instante
    if (_scroll.positions.length != 1) {
      return;
    }
    final double h = _rowHeight;
    final double top = index * h;
    final double viewport = _scroll.position.viewportDimension;
    if (top < _scroll.offset) {
      _scroll.jumpTo(top);
    } else if (top + h > _scroll.offset + viewport) {
      _scroll.jumpTo(top + h - viewport);
    }
  }

  static bool _isVertical(ScrollNotification n) => n.metrics.axis == Axis.vertical;

  static bool _isHorizontal(ScrollNotification n) => n.metrics.axis == Axis.horizontal;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyF, control: true, shift: true): _toggleFilterRow,
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true, shift: true): _toggleFilterRow,
      },
      child: Focus(
        focusNode: _focusNode,
        onKeyEvent: _onKey,
        // Las barras se dibujan aquí (siempre visibles); se desactivan las automáticas
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: LayoutBuilder(builder: _gridFor),
        ),
      ),
    );
  }

  Widget _gridFor(BuildContext context, BoxConstraints constraints) {
    final List<_Col<T>> probe = _layout.resolve(fits: true);
    final double minWidth = _layout.minWidth(probe);
    final bool fits = constraints.maxWidth >= minWidth;
    final List<_Col<T>> cols = fits ? probe : _layout.resolve(fits: false);
    final _GridView<T> view = _GridView<T>(
      grid: widget,
      cols: cols,
      density: _density,
      controller: _layout,
      // Columnas fijadas: se pintan desplazadas lo mismo que la rejilla
      hScroll: fits ? null : _hScroll,
      viewportWidth: constraints.maxWidth,
      gridWidth: fits ? constraints.maxWidth : minWidth,
    );
    Widget grid = _GridBody<T>(
      view: view,
      scroll: _scroll,
      focusNode: _focusNode,
      filterRow: _canFilterRow && _filterRow,
      onToggleFilterRow: _canFilterRow ? _toggleFilterRow : null,
      onToFirstRow: _toFirstRow,
    );
    if (!fits) {
      // No caben las columnas: desplazamiento horizontal en lugar de aplastarlas
      grid = Scrollbar(
        controller: _hScroll,
        thumbVisibility: true,
        trackVisibility: true,
        thickness: _kScrollbarThickness,
        radius: const Radius.circular(5),
        notificationPredicate: _isHorizontal,
        child: SingleChildScrollView(
          controller: _hScroll,
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: minWidth, height: constraints.maxHeight, child: grid),
        ),
      );
    }
    // Barra vertical en el borde visible, aunque la rejilla se desplace en horizontal.
    // Siempre envuelve a la rejilla (con o sin filas): si la estructura cambiara al
    // llegar los datos, la zona desplazable horizontal se recrearía y durante un
    // frame su controlador tendría dos posiciones.
    // Sin filas no hay lista enganchada al controlador: la barra no puede forzarse
    final bool hayFilas = widget.rows.isNotEmpty;
    return Scrollbar(
      controller: _scroll,
      thumbVisibility: hayFilas,
      trackVisibility: hayFilas,
      thickness: _kScrollbarThickness,
      radius: const Radius.circular(5),
      notificationPredicate: _isVertical,
      child: grid,
    );
  }
}
