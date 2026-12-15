import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslados_cells.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _celda(double ancho, Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: ancho,
        height: 32,
        child: Align(alignment: Alignment.centerLeft, child: child),
      ),
    ),
  ),
);

void main() {
  testWidgets('la hora urgente con reloj no desborda aunque la columna se estreche', (WidgetTester tester) async {
    for (final double ancho in <double>[68, 40, 24]) {
      await tester.pumpWidget(
        _celda(ancho, const PlanificarHoraCell(hora: '08:45', urgencia: UrgenciaTraslado.critica)),
      );
      expect(tester.takeException(), isNull, reason: 'ancho $ancho');
    }
  });

  testWidgets('necesidades con los 4 iconos y tipo con eslabón no desbordan', (WidgetTester tester) async {
    const TrasladoEntity t = TrasladoEntity(
      id: 't',
      requiereSillaRuedas: true,
      requiereCamilla: true,
      requiereAyuda: true,
      requiereAcompanante: true,
    );
    for (final double ancho in <double>[84, 40]) {
      await tester.pumpWidget(_celda(ancho, const PlanificarNecesidadesCell(traslado: t)));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(_celda(ancho / 2, const PlanificarTipoCell(ida: true, tipo: 'IDA', pareja: t)));
      expect(tester.takeException(), isNull);
    }
  });
}
