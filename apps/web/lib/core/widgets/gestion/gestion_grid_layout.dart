import 'package:ambutrack_web/core/widgets/gestion/gestion_column_filters.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_column.dart';

/// Densidad de las filas de la rejilla
enum GestionGridDensity {
  normal('Normal', 32, 34, 13, 8),
  compacta('Compacta', 26, 30, 12, 6),

  /// Máxima densidad, para pantallas de tráfico con muchas filas
  trafico('Tráfico', 28, 30, 12.5, 5);

  const GestionGridDensity(this.label, this.rowHeight, this.headerHeight, this.fontSize, this.cellPadding);

  final String label;
  final double rowHeight;
  final double headerHeight;
  final double fontSize;

  /// Margen horizontal de cada celda
  final double cellPadding;

  static GestionGridDensity? fromName(Object? name) =>
      GestionGridDensity.values.where((GestionGridDensity d) => d.name == name).firstOrNull;
}

/// Configuración de columnas de una rejilla elegida por el usuario.
///
/// La configuración se guarda por **título de columna** (no por posición), así que si en
/// el código se añade o quita una columna la configuración sigue valiendo:
/// las columnas nuevas aparecen al final y las que ya no existen se ignoran.
class GestionGridLayout {
  const GestionGridLayout({
    this.order = const <String>[],
    this.hidden = const <String>{},
    this.shown = const <String>{},
    this.widths = const <String, double>{},
    this.pinned = 0,
    this.density,
  });

  factory GestionGridLayout.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const GestionGridLayout();
    }
    final Object? widths = json['widths'];
    return GestionGridLayout(
      order: _strings(json['order']),
      hidden: _strings(json['hidden']).toSet(),
      shown: _strings(json['shown']).toSet(),
      widths: widths is Map
          ? <String, double>{
              for (final MapEntry<dynamic, dynamic> e in widths.entries)
                if (e.value is num) e.key.toString(): (e.value as num).toDouble(),
            }
          : const <String, double>{},
      pinned: (json['pinned'] as num?)?.toInt() ?? 0,
      // `compact` es el formato antiguo (solo había normal/compacta)
      density:
          GestionGridDensity.fromName(json['density']) ??
          (json['compact'] == true ? GestionGridDensity.compacta : null),
    );
  }

  /// Ancho mínimo al redimensionar a mano
  static const double minColumnWidth = 36;

  /// Títulos en el orden elegido (vacío = orden del código)
  final List<String> order;

  /// Títulos de las columnas ocultas
  final Set<String> hidden;

  /// Columnas "ocultas por defecto" que el usuario ha decidido mostrar
  final Set<String> shown;

  /// Ancho fijado a mano por título
  final Map<String, double> widths;

  /// Nº de columnas visibles fijadas a la izquierda (no se desplazan)
  final int pinned;

  /// Densidad elegida por el usuario (null = la de la rejilla por defecto)
  final GestionGridDensity? density;

  bool get isDefault =>
      order.isEmpty && hidden.isEmpty && shown.isEmpty && widths.isEmpty && pinned == 0 && density == null;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'order': order,
    'hidden': hidden.toList(),
    'shown': shown.toList(),
    'widths': widths,
    'pinned': pinned,
    if (density != null) 'density': density!.name,
    'compact': density == GestionGridDensity.compacta || density == GestionGridDensity.trafico,
  };

  GestionGridLayout copyWith({
    List<String>? order,
    Set<String>? hidden,
    Set<String>? shown,
    Map<String, double>? widths,
    int? pinned,
  }) {
    return GestionGridLayout(
      order: order ?? this.order,
      hidden: hidden ?? this.hidden,
      shown: shown ?? this.shown,
      widths: widths ?? this.widths,
      pinned: pinned ?? this.pinned,
      density: density,
    );
  }

  /// Copia con otra densidad (null = la de la rejilla por defecto)
  GestionGridLayout withDensity(GestionGridDensity? value) => GestionGridLayout(
    order: order,
    hidden: hidden,
    shown: shown,
    widths: widths,
    pinned: pinned,
    density: value,
  );

  /// Índices (de [columns]) de todas las columnas en el orden elegido,
  /// visibles u ocultas. Las columnas que no están en [order] van al final
  /// en su posición del código.
  List<int> orderedIndexes<T>(List<GestionColumn<T>> columns) {
    final Map<String, int> porTitulo = <String, int>{for (int i = 0; i < columns.length; i++) columns[i].label: i};
    final List<int> result = <int>[
      for (final String label in order)
        if (porTitulo.containsKey(label)) porTitulo[label]!,
    ];
    final Set<int> usados = result.toSet();
    for (int i = 0; i < columns.length; i++) {
      if (!usados.contains(i)) {
        // Columna nueva: detrás de la que la precede en el código
        final int anterior = result.indexOf(i - 1);
        result.insert(anterior < 0 ? result.length : anterior + 1, i);
        usados.add(i);
      }
    }
    return result;
  }

  /// La columna está oculta (a mano, o por defecto y sin mostrar)
  bool isHidden<T>(GestionColumn<T> c) => hidden.contains(c.label) || (c.hiddenByDefault && !shown.contains(c.label));

  /// Índices visibles en orden (nunca vacío si hay columnas)
  List<int> visibleIndexes<T>(List<GestionColumn<T>> columns) {
    final List<int> visibles = orderedIndexes(columns).where((int i) => !isHidden(columns[i])).toList();
    return visibles.isEmpty && columns.isNotEmpty ? <int>[0] : visibles;
  }

  /// Mueve la columna [from] delante de [before] (null = al final)
  GestionGridLayout move<T>(List<GestionColumn<T>> columns, int from, int? before) {
    final List<int> idx = orderedIndexes(columns)..remove(from);
    final int pos = before == null ? idx.length : idx.indexOf(before);
    idx.insert(pos < 0 ? idx.length : pos, from);
    return copyWith(order: <String>[for (final int i in idx) columns[i].label]);
  }

  /// Orden completo por títulos (para el diálogo de columnas)
  GestionGridLayout withOrder<T>(List<GestionColumn<T>> columns, List<int> indexes) =>
      copyWith(order: <String>[for (final int i in indexes) columns[i].label]);

  GestionGridLayout withHidden(String label, {required bool hide}) {
    final Set<String> nextHidden = Set<String>.of(hidden);
    final Set<String> nextShown = Set<String>.of(shown);
    if (hide) {
      nextHidden.add(label);
      nextShown.remove(label);
    } else {
      nextHidden.remove(label);
      nextShown.add(label);
    }
    return copyWith(hidden: nextHidden, shown: nextShown);
  }

  GestionGridLayout withWidth(String label, double? width) {
    final Map<String, double> next = Map<String, double>.of(widths);
    if (width == null) {
      next.remove(label);
    } else {
      next[label] = width.clamp(minColumnWidth, 900).roundToDouble();
    }
    return copyWith(widths: next);
  }

  static List<String> _strings(Object? raw) => raw is List
      ? <String>[
          for (final Object? e in raw)
            if (e != null) e.toString(),
        ]
      : <String>[];
}

/// Vista guardada: configuración de columnas + filtros + orden, con nombre
class GestionGridView {
  const GestionGridView({
    required this.name,
    required this.layout,
    this.filters = const <String, dynamic>{},
    this.sort,
  });

  factory GestionGridView.fromJson(Map<String, dynamic> json) {
    final Object? filters = json['filters'];
    final Object? sort = json['sort'];
    return GestionGridView(
      name: json['name']?.toString() ?? 'Vista',
      layout: GestionGridLayout.fromJson(json['layout'] as Map<String, dynamic>?),
      filters: filters is Map<String, dynamic> ? filters : const <String, dynamic>{},
      sort: sort is Map<String, dynamic> ? sort : null,
    );
  }

  final String name;
  final GestionGridLayout layout;

  /// `{values: {título: [valores]}, texts: {título: texto}}`
  final Map<String, dynamic> filters;

  /// `{column: título, ascending: bool}`
  final Map<String, dynamic>? sort;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'layout': layout.toJson(),
    'filters': filters,
    if (sort != null) 'sort': sort,
  };

  /// Captura filtros y orden actuales (por título de columna)
  static GestionGridView capture<T>({
    required String name,
    required GestionGridLayout layout,
    required List<GestionColumn<T>> columns,
    required GestionColumnFilters filters,
    required GestionSort sort,
  }) {
    String? label(int i) => i < columns.length ? columns[i].label : null;
    final int? sortIndex = sort.columnIndex;
    return GestionGridView(
      name: name,
      layout: layout,
      filters: <String, dynamic>{
        'values': <String, dynamic>{
          for (final MapEntry<int, Set<String>> e in filters.values.entries)
            if (label(e.key) != null) label(e.key)!: e.value.toList(),
        },
        'texts': <String, dynamic>{
          for (final MapEntry<int, String> e in filters.texts.entries)
            if (label(e.key) != null) label(e.key)!: e.value,
        },
      },
      sort: sortIndex == null || label(sortIndex) == null
          ? null
          : <String, dynamic>{'column': label(sortIndex), 'ascending': sort.ascending},
    );
  }

  /// Filtros de la vista traducidos a índices de [columns]
  GestionColumnFilters filtersFor<T>(List<GestionColumn<T>> columns) {
    final Map<String, int> idx = <String, int>{for (int i = 0; i < columns.length; i++) columns[i].label: i};
    final Object? values = filters['values'];
    final Object? texts = filters['texts'];
    return GestionColumnFilters(
      <int, Set<String>>{
        if (values is Map)
          for (final MapEntry<dynamic, dynamic> e in values.entries)
            if (idx.containsKey(e.key) && e.value is List)
              idx[e.key]!: <String>{for (final Object? v in e.value as List<dynamic>) v.toString()},
      },
      <int, String>{
        if (texts is Map)
          for (final MapEntry<dynamic, dynamic> e in texts.entries)
            if (idx.containsKey(e.key)) idx[e.key]!: e.value.toString(),
      },
    );
  }

  /// Orden de la vista traducido a índices de [columns]
  GestionSort? sortFor<T>(List<GestionColumn<T>> columns) {
    final Map<String, dynamic>? s = sort;
    if (s == null) {
      return null;
    }
    final int i = columns.indexWhere((GestionColumn<T> c) => c.label == s['column']);
    return i < 0 ? null : GestionSort(columnIndex: i, ascending: s['ascending'] != false);
  }
}

/// Lo que se guarda de una rejilla: configuración actual + vistas
class GestionGridPrefs {
  const GestionGridPrefs({this.layout = const GestionGridLayout(), this.views = const <GestionGridView>[]});

  factory GestionGridPrefs.fromJson(Map<String, dynamic>? json) {
    final Object? views = json?['views'];
    return GestionGridPrefs(
      layout: GestionGridLayout.fromJson(json?['layout'] as Map<String, dynamic>?),
      views: views is List
          ? <GestionGridView>[
              for (final Object? v in views)
                if (v is Map<String, dynamic>) GestionGridView.fromJson(v),
            ]
          : const <GestionGridView>[],
    );
  }

  final GestionGridLayout layout;
  final List<GestionGridView> views;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'layout': layout.toJson(),
    'views': <Map<String, dynamic>>[for (final GestionGridView v in views) v.toJson()],
  };

  GestionGridPrefs copyWith({GestionGridLayout? layout, List<GestionGridView>? views}) =>
      GestionGridPrefs(layout: layout ?? this.layout, views: views ?? this.views);

  /// Añade o reemplaza (mismo nombre) una vista
  GestionGridPrefs withView(GestionGridView view) => copyWith(
    views: <GestionGridView>[
      for (final GestionGridView v in views)
        if (v.name != view.name) v,
      view,
    ],
  );

  GestionGridPrefs withoutView(String name) => copyWith(
    views: <GestionGridView>[
      for (final GestionGridView v in views)
        if (v.name != name) v,
    ],
  );
}
