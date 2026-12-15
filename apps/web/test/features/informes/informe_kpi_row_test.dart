import 'package:ambutrack_web/features/informes/domain/informe_models.dart';
import 'package:ambutrack_web/features/informes/presentation/widgets/informe_kpi_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final double ancho in <double>[900, 1400, 2000]) {
    testWidgets('las tarjetas KPI con detalle no se desbordan ($ancho px)', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: ancho,
              child: const Column(
                children: <Widget>[
                  InformeKpiRow(
                    kpis: <InformeKpi>[
                      InformeKpi(label: 'Servicios del periodo', valor: '62'),
                      InformeKpi(label: 'Finalizados', valor: '2', detalle: '3,2 %'),
                      InformeKpi(label: 'Km en servicio', valor: '0', detalle: 'Servicios finalizados'),
                      InformeKpi(label: 'Duración media', valor: '—', detalle: '0 con duración registrada'),
                      InformeKpi(label: 'Aceptación conductor', valor: '—', detalle: 'Media envío → recibido'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Servicios finalizados'), findsOneWidget);
    });
  }
}
