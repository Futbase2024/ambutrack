import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_column.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_text_filter.dart';

/// Texto con el que se muestran los valores vacíos en el filtro de columna
const String kGestionFiltroVacio = '(Vacío)';

/// Filtros por columna estilo Excel:
/// - [values]: valores aceptados por columna (menú del embudo / desplegable)
/// - [texts]: texto escrito en la fila de filtros (ver [GestionTextFilter])
///
/// Una fila pasa si cumple todas las columnas filtradas (Y entre columnas,
/// O entre los valores de una misma columna).
class GestionColumnFilters {
  const GestionColumnFilters([this.values = const <int, Set<String>>{}, this.texts = const <int, String>{}]);

  /// Índice de columna → valores aceptados
  final Map<int, Set<String>> values;

  /// Índice de columna → texto de búsqueda de la fila de filtros
  final Map<int, String> texts;

  bool get isEmpty => values.isEmpty && texts.isEmpty;

  bool isActive(int column) => values.containsKey(column) || texts.containsKey(column);

  /// Valores aceptados en [column] (null = sin filtro)
  Set<String>? of(int column) => values[column];

  /// Texto de búsqueda de [column] ('' = sin filtro)
  String textOf(int column) => texts[column] ?? '';

  /// Copia con el filtro de valores de [column] cambiado. `null` lo quita.
  GestionColumnFilters withColumn(int column, Set<String>? accepted) {
    final Map<int, Set<String>> next = Map<int, Set<String>>.of(values);
    if (accepted == null) {
      next.remove(column);
    } else {
      next[column] = accepted;
    }
    return GestionColumnFilters(next, texts);
  }

  /// Copia con el texto de [column] cambiado. Vacío lo quita.
  GestionColumnFilters withText(int column, String text) {
    final Map<int, String> next = Map<int, String>.of(texts);
    if (text.trim().isEmpty) {
      next.remove(column);
    } else {
      next[column] = text;
    }
    return GestionColumnFilters(values, next);
  }

  /// Valor de filtro normalizado de una fila en una columna
  static String valueOf<T>(GestionColumn<T> column, T item) {
    final String raw = column.filterValue!(item).trim();
    return raw.isEmpty ? kGestionFiltroVacio : raw;
  }

  /// Filas que cumplen todos los filtros (salvo los de la columna [except])
  List<T> apply<T>(List<T> rows, List<GestionColumn<T>> columns, {int? except}) {
    bool usable(int i) => i != except && i < columns.length && columns[i].filterable;
    final List<MapEntry<int, Set<String>>> porValor = values.entries
        .where((MapEntry<int, Set<String>> e) => usable(e.key))
        .toList();
    final List<MapEntry<int, String>> porTexto = texts.entries
        .where((MapEntry<int, String> e) => usable(e.key))
        .toList();
    if (porValor.isEmpty && porTexto.isEmpty) {
      return rows;
    }
    return rows
        .where(
          (T item) =>
              porValor.every((MapEntry<int, Set<String>> e) => e.value.contains(valueOf(columns[e.key], item))) &&
              porTexto.every(
                (MapEntry<int, String> e) => GestionTextFilter.matches(columns[e.key].filterValue!(item), e.value),
              ),
        )
        .toList();
  }

  /// Valores distintos de [column] en [rows], ordenados (vacío al final)
  static List<String> distinct<T>(List<T> rows, GestionColumn<T> column) {
    final Set<String> unicos = <String>{for (final T item in rows) valueOf(column, item)};
    return unicos.toList()..sort((String a, String b) {
      if (a == kGestionFiltroVacio) {
        return 1;
      }
      if (b == kGestionFiltroVacio) {
        return -1;
      }
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
  }

  /// Máximo de valores que se enumeran; con más se resume como "N seleccionados"
  static const int _maxValoresDescritos = 5;

  static String _valores(Set<String> valores) =>
      valores.length > _maxValoresDescritos ? '${valores.length} seleccionados' : valores.join(', ');

  /// Descripción legible, p. ej. "Estado: Baja, Mantenimiento · Nombre «juan»"
  List<String> describe<T>(List<GestionColumn<T>> columns) {
    return <String>[
      for (final MapEntry<int, Set<String>> e in values.entries)
        if (e.key < columns.length) '${columns[e.key].label}: ${_valores(e.value)}',
      for (final MapEntry<int, String> e in texts.entries)
        if (e.key < columns.length) '${columns[e.key].label} «${e.value.trim()}»',
    ];
  }
}
