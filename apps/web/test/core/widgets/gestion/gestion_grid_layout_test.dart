import 'package:ambutrack_web/core/widgets/gestion/gestion_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

GestionColumn<String> _col(String label, {bool hidden = false}) =>
    GestionColumn<String>(label: label, cell: Text.new, filterValue: (String s) => s, hiddenByDefault: hidden);

void main() {
  final List<GestionColumn<String>> cols = <GestionColumn<String>>[
    _col('A'),
    _col('B'),
    _col('C'),
    _col('Opcional', hidden: true),
  ];

  test('sin configuración: orden del código y las opcionales ocultas', () {
    const GestionGridLayout l = GestionGridLayout();
    expect(l.orderedIndexes(cols), <int>[0, 1, 2, 3]);
    expect(l.visibleIndexes(cols), <int>[0, 1, 2]);
  });

  test('mover una columna delante de otra y al final', () {
    final GestionGridLayout l = const GestionGridLayout().move(cols, 2, 0);
    expect(l.visibleIndexes(cols), <int>[2, 0, 1]);
    expect(l.move(cols, 2, null).visibleIndexes(cols), <int>[0, 1, 2]);
  });

  test('una columna nueva en el código aparece tras la que la precede', () {
    const GestionGridLayout l = GestionGridLayout(order: <String>['C', 'A']);
    // B y Opcional no estaban guardadas: B va detrás de A y Opcional detrás de C
    expect(l.orderedIndexes(cols), <int>[2, 3, 0, 1]);
  });

  test('ocultar/mostrar, incluidas las opcionales, y nunca dejar 0 columnas', () {
    final GestionGridLayout l = const GestionGridLayout()
        .withHidden('B', hide: true)
        .withHidden('Opcional', hide: false);
    expect(l.visibleIndexes(cols), <int>[0, 2, 3]);
    const GestionGridLayout todas = GestionGridLayout(hidden: <String>{'A', 'B', 'C'});
    expect(todas.visibleIndexes(cols), <int>[0]);
  });

  test('anchos con límites y viaje de ida y vuelta por JSON', () {
    final GestionGridLayout l = const GestionGridLayout(
      pinned: 2,
      density: GestionGridDensity.trafico,
    ).withWidth('A', 10).withWidth('B', 180.4);
    expect(l.widths, <String, double>{'A': GestionGridLayout.minColumnWidth, 'B': 180});
    final GestionGridLayout copia = GestionGridLayout.fromJson(l.toJson());
    expect(copia.widths, l.widths);
    expect(copia.pinned, 2);
    expect(copia.density, GestionGridDensity.trafico);
    expect(GestionGridLayout.fromJson(null).isDefault, isTrue);
  });

  test('las preferencias antiguas con "compact" se leen como densidad compacta', () {
    expect(GestionGridLayout.fromJson(<String, dynamic>{'compact': true}).density, GestionGridDensity.compacta);
    expect(GestionGridLayout.fromJson(<String, dynamic>{'compact': false}).density, isNull);
  });

  test('una vista guarda filtros y orden por título y se recupera aunque cambie el orden de columnas', () {
    final GestionGridView vista = GestionGridView.capture<String>(
      name: 'Mañana',
      layout: const GestionGridLayout(),
      columns: cols,
      filters: const GestionColumnFilters(
        <int, Set<String>>{
          1: <String>{'x'},
        },
        <int, String>{2: 'abc'},
      ),
      sort: const GestionSort(columnIndex: 2, ascending: false),
    );
    final GestionGridPrefs prefs = GestionGridPrefs.fromJson(const GestionGridPrefs().withView(vista).toJson());
    final List<GestionColumn<String>> reordenadas = <GestionColumn<String>>[cols[2], cols[0], cols[1]];
    final GestionGridView v = prefs.views.single;
    expect(v.filtersFor(reordenadas).values, <int, Set<String>>{
      2: <String>{'x'},
    });
    expect(v.filtersFor(reordenadas).texts, <int, String>{0: 'abc'});
    expect(v.sortFor(reordenadas)?.columnIndex, 0);
    expect(v.sortFor(reordenadas)?.ascending, isFalse);
  });
}
