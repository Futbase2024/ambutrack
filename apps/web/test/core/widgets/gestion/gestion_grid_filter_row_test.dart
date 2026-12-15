import 'package:ambutrack_web/core/widgets/gestion/gestion_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Persona {
  const _Persona(this.nombre, this.edad, this.estado);
  final String nombre;
  final int edad;
  final String estado;
}

const List<_Persona> _todas = <_Persona>[
  _Persona('Juan García', 76, 'Activo'),
  _Persona('Juan Gómez', 26, 'Activo'),
  _Persona('Ramona Villa', 26, 'Inactivo'),
];

final List<GestionColumn<_Persona>> _columnas = <GestionColumn<_Persona>>[
  GestionColumn<_Persona>(
    label: 'Nombre',
    flex: 3,
    cell: (_Persona p) => Text(p.nombre),
    filterValue: (_Persona p) => p.nombre,
  ),
  GestionColumn<_Persona>(
    label: 'Edad',
    width: 80,
    cell: (_Persona p) => Text('${p.edad}'),
    filterValue: (_Persona p) => '${p.edad}',
  ),
  GestionColumn<_Persona>(
    label: 'Estado',
    width: 110,
    cell: (_Persona p) => Text(p.estado),
    filterValue: (_Persona p) => p.estado,
    filterKind: GestionFilterKind.lista,
  ),
];

class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  GestionColumnFilters _filters = const GestionColumnFilters();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 700,
          height: 400,
          child: GestionGrid<_Persona>(
            columns: _columnas,
            rows: _filters.apply(_todas, _columnas),
            filterSource: _todas,
            rowId: (_Persona p) => p.nombre,
            onSelect: (_) {},
            filters: _filters,
            onFiltersChanged: (GestionColumnFilters f) => setState(() => _filters = f),
          ),
        ),
      ),
    );
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('la fila de filtros filtra por texto y por operador numérico', (WidgetTester tester) async {
    await tester.pumpWidget(const _Host());
    await tester.pumpAndSettle();

    // Dos buscadores (Nombre, Edad) y el desplegable de Estado
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Todos'), findsOneWidget);
    expect(find.text('Ramona Villa'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'juan');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ramona Villa'), findsNothing);
    expect(find.text('Juan García'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '>30');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Juan Gómez'), findsNothing);
    expect(find.text('Juan García'), findsOneWidget);

    // Botón de la celda "#": quitar todos los filtros de columna
    await tester.tap(find.byIcon(Icons.filter_alt_off_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Ramona Villa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el menú de la cabecera "#" oculta la fila y lo recuerda', (WidgetTester tester) async {
    await tester.pumpWidget(const _Host());
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));

    // "#" abre el menú de la rejilla; "Fila de filtros" la oculta
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fila de filtros (Ctrl+Shift+F)'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);

    // Nueva instancia: recupera la preferencia guardada
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const _Host());
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
  });
}
