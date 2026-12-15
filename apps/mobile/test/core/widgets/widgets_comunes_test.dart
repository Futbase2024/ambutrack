import 'dart:io';

import 'package:ambutrack_mobile/core/services/cola_offline_service.dart';
import 'package:ambutrack_mobile/core/widgets/buttons/slide_to_confirm.dart';
import 'package:ambutrack_mobile/core/widgets/offline/pendientes_sync_banner.dart';
import 'package:ambutrack_mobile/core/widgets/states/states.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/hive_temporal.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('SlideToConfirm', () {
    Future<void> pintar(WidgetTester tester, VoidCallback alConfirmar) {
      return tester.pumpWidget(_app(Padding(
        padding: const EdgeInsets.all(16),
        child: SlideToConfirm(
          label: 'Llegada a origen',
          icon: Icons.location_on,
          color: Colors.black,
          onConfirm: () async => alConfirmar(),
        ),
      )));
    }

    testWidgets('confirma al deslizar hasta el final', (WidgetTester tester) async {
      int confirmaciones = 0;
      await pintar(tester, () => confirmaciones++);

      await tester.drag(find.byIcon(Icons.location_on), const Offset(800, 0));
      await tester.pumpAndSettle();

      expect(confirmaciones, 1);
    });

    testWidgets('NO confirma con un toque o un arrastre corto', (WidgetTester tester) async {
      int confirmaciones = 0;
      await pintar(tester, () => confirmaciones++);

      await tester.tap(find.byIcon(Icons.location_on));
      await tester.drag(find.byIcon(Icons.location_on), const Offset(60, 0));
      await tester.pumpAndSettle();

      expect(confirmaciones, 0);
    });
  });

  group('Estados comunes', () {
    testWidgets('AppErrorState muestra el mensaje y reintenta', (WidgetTester tester) async {
      int reintentos = 0;
      await tester.pumpWidget(_app(AppErrorState(message: 'Sin conexión', onRetry: () => reintentos++)));

      expect(find.text('Sin conexión'), findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      expect(reintentos, 1);
    });

    testWidgets('AppEmptyState es desplazable (compatible con RefreshIndicator)', (WidgetTester tester) async {
      await tester.pumpWidget(_app(const AppEmptyState(icon: Icons.inbox, title: 'No hay traslados')));

      expect(find.text('No hay traslados'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });

  group('PendientesSyncBanner', () {
    late Directory dir;
    late ColaOfflineService cola;

    testWidgets('se oculta sin pendientes y aparece al encolar', (WidgetTester tester) async {
      await tester.runAsync(() async {
        dir = await iniciarHiveTemporal();
        cola = ColaOfflineService();
        await cola.init();
      });
      await tester.pumpWidget(_app(PendientesSyncBanner(cola: cola)));
      expect(find.textContaining('sin conexión'), findsNothing);

      await tester.runAsync(() => cola.encolar(OperacionPendiente(
            id: '1',
            tipo: 'cambio_estado_traslado',
            clave: 't1',
            payload: const <String, dynamic>{},
            creadaEn: DateTime(2026, 11, 26),
          )));
      await tester.pumpAndSettle();

      expect(find.textContaining('1 cambio guardado sin conexión'), findsOneWidget);
      await tester.runAsync(() => cerrarHiveTemporal(dir));
    });
  });
}
