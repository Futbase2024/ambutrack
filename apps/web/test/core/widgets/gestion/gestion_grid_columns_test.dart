import 'package:ambutrack_web/core/preferencias_rejilla/preferencias_rejilla_store.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final List<GestionColumn<String>> _cols = <GestionColumn<String>>[
  for (final String l in <String>['Uno', 'Dos', 'Tres'])
    GestionColumn<String>(label: l, width: 120, cell: (String s) => Text('$l-$s')),
  GestionColumn<String>(label: 'Extra', width: 120, hiddenByDefault: true, cell: (String s) => Text('Extra-$s')),
];

Widget _host({double width = 800}) => MaterialApp(
  home: Scaffold(
    body: SizedBox(
      width: width,
      height: 300,
      child: GestionGrid<String>(
        layoutKey: 'test_grid',
        columns: _cols,
        rows: const <String>['a', 'b'],
        rowId: (String s) => s,
        onSelect: (_) {},
      ),
    ),
  ),
);

/// Títulos de cabecera en el orden en que se pintan (de izquierda a derecha)
List<String> _orden(WidgetTester tester) {
  return <String>['UNO', 'DOS', 'TRES', 'EXTRA'].where((String t) => find.text(t).evaluate().isNotEmpty).toList()..sort(
    (String a, String b) =>
        tester.getTopLeft(find.text(a).first).dx.compareTo(tester.getTopLeft(find.text(b).first).dx),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PreferenciasRejillaStore.instance.clear();
  });

  testWidgets('la columna opcional empieza oculta', (WidgetTester tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(_orden(tester), <String>['UNO', 'DOS', 'TRES']);
  });

  testWidgets('clic derecho en la cabecera → ocultar columna (y se recuerda)', (WidgetTester tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    await tester.tap(find.text('DOS'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocultar columna'));
    await tester.pumpAndSettle();
    expect(_orden(tester), <String>['UNO', 'TRES']);

    // Otra instancia de la misma pantalla sale igual (caché de preferencias)
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(_orden(tester), <String>['UNO', 'TRES']);
    await tester.pump(const Duration(seconds: 1)); // guardado diferido
  });

  testWidgets('arrastrar una cabecera la mueve delante de otra', (WidgetTester tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    final TestGesture g = await tester.startGesture(tester.getCenter(find.text('TRES')));
    await g.moveBy(const Offset(-20, 0));
    await g.moveTo(tester.getCenter(find.text('UNO').first));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(_orden(tester), <String>['TRES', 'UNO', 'DOS']);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('arrastrar el borde cambia el ancho de la columna', (WidgetTester tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    final double antes = tester.getTopLeft(find.text('DOS')).dx;
    // Borde derecho de "UNO": 120 px después del inicio de la columna
    final Offset borde = Offset(
      tester.getTopLeft(find.text('UNO')).dx - 8 + 120 - 3,
      tester.getCenter(find.text('UNO')).dy,
    );
    // En web se usa ratón (con el dedo, el doble toque de "ajustar" compite con el arrastre)
    final TestGesture g = await tester.startGesture(borde, kind: PointerDeviceKind.mouse);
    for (int i = 0; i < 6; i++) {
      await g.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('DOS')).dx, greaterThan(antes + 40));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('diálogo de columnas: mostrar la opcional y filas compactas', (WidgetTester tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Columnas…'));
    await tester.pumpAndSettle();
    // "Extra" es la última de la lista
    await tester.tap(find.byType(Checkbox).last);
    await tester.ensureVisible(find.text('Compacta'));
    await tester.tap(find.text('Compacta'));
    await tester.pump();
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();
    expect(_orden(tester), <String>['UNO', 'DOS', 'TRES', 'EXTRA']);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('llegan las filas a una rejilla vacía con desplazamiento horizontal y columna fijada', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const _Carga());
    await tester.pumpAndSettle();
    await tester.tap(find.text('UNO'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fijar hasta esta columna'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('cargar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Uno-a'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('con columnas fijadas y desplazamiento horizontal no hay errores', (WidgetTester tester) async {
    await tester.pumpWidget(_host(width: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UNO'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fijar hasta esta columna'));
    await tester.pumpAndSettle();
    final double x = tester.getTopLeft(find.text('UNO')).dx;
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(-150, 0));
    await tester.pumpAndSettle();
    // La columna fijada no se ha movido
    expect(tester.getTopLeft(find.text('UNO')).dx, x);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
  });
}

class _Carga extends StatefulWidget {
  const _Carga();

  @override
  State<_Carga> createState() => _CargaState();
}

class _CargaState extends State<_Carga> {
  List<String> _filas = const <String>[];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: <Widget>[
            TextButton(onPressed: () => setState(() => _filas = const <String>['a', 'b']), child: const Text('cargar')),
            SizedBox(
              width: 300,
              height: 300,
              child: GestionGrid<String>(
                layoutKey: 'test_carga',
                columns: _cols,
                rows: _filas,
                rowId: (String s) => s,
                onSelect: (_) {},
              ),
            ),
          ],
        ),
      ),
    );
  }
}
