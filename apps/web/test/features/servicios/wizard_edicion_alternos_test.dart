import 'package:ambutrack_web/features/servicios/domain/entities/configuracion_dia.dart';
import 'package:ambutrack_web/features/servicios/domain/entities/dia_semana.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/formulario/logic/servicio_wizard_mapeos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<ConfiguracionDia> _dias(Map<String, dynamic> config, String clave) => (config[clave] as List<dynamic>)
    .map((Object? j) => ConfiguracionDia.fromJson(j! as Map<String, dynamic>))
    .toList();

void main() {
  const TimeOfDay hora = TimeOfDay(hour: 9, minute: 30);

  group('Edición de días alternos', () {
    test('reconstruye pares e impares con los 7 días activos a la hora guardada', () {
      final Map<String, dynamic> config = configuracionDiasAlternosParaEdicion(
        horaIda: hora,
        tiempoEspera: 45,
        vuelta: true,
      );

      for (final String clave in <String>['pares', 'impares']) {
        final List<ConfiguracionDia> dias = _dias(config, clave);
        expect(dias.map((ConfiguracionDia d) => d.diaSemana), DiaSemana.values);
        expect(dias.every((ConfiguracionDia d) => d.ida && d.vuelta), isTrue);
        expect(dias.every((ConfiguracionDia d) => d.horaIda == hora), isTrue);
        expect(dias.every((ConfiguracionDia d) => d.tiempoEspera == 45), isTrue);
      }
    });

    test('sin vuelta en el motivo, los días quedan solo con ida', () {
      final Map<String, dynamic> config = configuracionDiasAlternosParaEdicion(
        horaIda: hora,
        tiempoEspera: 0,
        vuelta: false,
      );
      expect(_dias(config, 'pares').any((ConfiguracionDia d) => d.vuelta), isFalse);
    });
  });

  group('Edición de semanas alternas', () {
    test('reconstruye los días guardados como la semanal', () {
      final Map<String, dynamic> config = configuracionSemanalParaEdicion(
        diasSemana: <int>[1, 3, 5],
        horaIda: hora,
        tiempoEspera: 30,
        vuelta: false,
      );

      final List<ConfiguracionDia> dias = _dias(config, 'dias');
      expect(
        dias.map((ConfiguracionDia d) => d.diaSemana),
        <DiaSemana>[DiaSemana.fromValor(1), DiaSemana.fromValor(3), DiaSemana.fromValor(5)],
      );
      expect(dias.every((ConfiguracionDia d) => d.ida && d.horaIda == hora), isTrue);
    });
  });
}
