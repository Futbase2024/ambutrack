part of 'gestion_grid.dart';

/// Marcado de filas con casillas
extension _GridChecks<T> on GestionGrid<T> {
  /// Marca o desmarca una fila
  void toggleChecked(String id) {
    final Set<String> next = Set<String>.of(checkedIds ?? const <String>{});
    if (!next.remove(id)) {
      next.add(id);
    }
    onCheckedChanged?.call(next);
  }

  /// Marca o desmarca todas las filas visibles
  void toggleAllChecked() {
    final Set<String> visibles = <String>{for (final T r in rows) rowId(r)};
    final Set<String> next = Set<String>.of(checkedIds ?? const <String>{});
    if (visibles.every(next.contains)) {
      next.removeAll(visibles);
    } else {
      next.addAll(visibles);
    }
    onCheckedChanged?.call(next);
  }

  /// Estado de la casilla de cabecera (null = parcial)
  bool? get allCheckedState {
    final int marcadas = rows.where((T r) => checkedIds?.contains(rowId(r)) ?? false).length;
    if (marcadas == 0) {
      return false;
    }
    return marcadas == rows.length ? true : null;
  }
}
