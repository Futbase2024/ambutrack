import 'package:ambutrack_web/features/servicios/domain/entities/configuracion_dia.dart';
import 'package:ambutrack_web/features/servicios/domain/entities/dia_semana.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/formulario/logic/servicio_wizard_mapeos.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/formulario/steps/step_2_modalidad/widgets/config_dias_alternos_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const TimeOfDay hora = TimeOfDay(hour: 9, minute: 30);

  group('Edición de semanas alternas', () {
    test('reconstruye los días guardados como la semanal', () {
      final Map<String, dynamic> config = configuracionSemanalParaEdicion(
        diasSemana: <int>[1, 3, 5],
        horaIda: hora,
        tiempoEspera: 30,
        vuelta: false,
      );

      final List<ConfiguracionDia> dias = (config['dias'] as List<dynamic>)
          .map((Object? j) => ConfiguracionDia.fromJson(j! as Map<String, dynamic>))
          .toList();
      expect(
        dias.map((ConfiguracionDia d) => d.diaSemana),
        <DiaSemana>[DiaSemana.fromValor(1), DiaSemana.fromValor(3), DiaSemana.fromValor(5)],
      );
      expect(dias.every((ConfiguracionDia d) => d.ida && d.horaIda == hora), isTrue);
    });
  });

  group('Días alternos: día sí, día no desde la fecha de inicio', () {
    Future<void> pintar(WidgetTester tester, {DateTime? inicio, DateTime? fin, TimeOfDay? horaIda}) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConfigDiasAlternosInfo(
              fechaInicio: inicio,
              fechaFin: fin,
              horaEnCentro: horaIda,
              conVuelta: true,
              tiempoEspera: 45,
            ),
          ),
        ),
      );
    }

    testWidgets('la vista previa salta un día cada vez, también en fin de semana', (WidgetTester tester) async {
      // 7/12/2026 es lunes
      await pintar(tester, inicio: DateTime(2026, 12, 7), horaIda: hora);

      for (final String fecha in <String>['lun 7 dic', 'mié 9 dic', 'vie 11 dic', 'dom 13 dic', 'mar 15 dic']) {
        expect(find.text(fecha), findsOneWidget);
      }
      expect(find.text('mar 8 dic'), findsNothing);
      expect(find.text('Hora de ida: 09:30'), findsOneWidget);
      expect(find.textContaining('10:15'), findsOneWidget); // vuelta = 09:30 + 45 min
    });

    testWidgets('respeta la fecha de fin', (WidgetTester tester) async {
      await pintar(tester, inicio: DateTime(2026, 12, 7), fin: DateTime(2026, 12, 10), horaIda: hora);

      expect(find.text('lun 7 dic'), findsOneWidget);
      expect(find.text('mié 9 dic'), findsOneWidget);
      expect(find.text('vie 11 dic'), findsNothing);
      expect(find.text('…'), findsNothing);
    });

    testWidgets('sin fecha ni hora avisa de que faltan en el paso 1', (WidgetTester tester) async {
      await pintar(tester);

      expect(find.textContaining('indícala en el paso 1'), findsOneWidget);
      expect(find.textContaining('Selecciona la fecha de inicio'), findsOneWidget);
    });
  });
}
