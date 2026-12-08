import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/registro_horario/domain/services/jornadas_semana.dart';
import 'package:flutter_test/flutter_test.dart';

RegistroHorarioEntity _f(String tipo, DateTime hora, {String? notas}) => RegistroHorarioEntity(
      id: '$tipo-${hora.toIso8601String()}',
      createdAt: hora,
      updatedAt: hora,
      personalId: 'p1',
      tipo: tipo,
      fechaHora: hora,
      notas: notas,
    );

void main() {
  // Martes 8 de diciembre de 2026, 09:30
  final DateTime ahora = DateTime(2026, 12, 8, 9, 30);

  test('inicioSemana devuelve el lunes a las 00:00', () {
    expect(JornadasSemana.inicioSemana(ahora), DateTime(2026, 12, 7));
    expect(JornadasSemana.inicioSemana(DateTime(2026, 12, 13, 23)), DateTime(2026, 12, 7));
  });

  test('jornada cerrada y jornada en curso suman horas de hoy y de la semana', () {
    final JornadasSemana s = JornadasSemana.calcular(<RegistroHorarioEntity>[
      _f('entrada', DateTime(2026, 12, 7, 7)),
      _f('salida', DateTime(2026, 12, 7, 15)),
      _f('entrada', DateTime(2026, 12, 8, 7)),
    ], ahora);

    expect(s.jornadas, hasLength(2));
    expect(s.jornadas.first.enCurso, isTrue);
    expect(s.horasHoy, const Duration(hours: 2, minutes: 30));
    expect(s.horasSemana, const Duration(hours: 10, minutes: 30));
  });

  test('un cambio de vehículo no corta la jornada', () {
    final JornadasSemana s = JornadasSemana.calcular(<RegistroHorarioEntity>[
      _f('entrada', DateTime(2026, 12, 7, 7)),
      _f('salida', DateTime(2026, 12, 7, 10), notas: notaCambioVehiculo),
      _f('entrada', DateTime(2026, 12, 7, 10, 10), notas: notaCambioVehiculo),
      _f('salida', DateTime(2026, 12, 7, 15)),
    ], ahora);

    expect(s.jornadas, hasLength(1));
    expect(s.jornadas.single.inicio, DateTime(2026, 12, 7, 7));
    expect(s.jornadas.single.fin, DateTime(2026, 12, 7, 15));
    expect(s.jornadas.single.duracion, const Duration(hours: 7, minutes: 50));
  });

  test('la jornada nocturna del domingo cuenta en la semana anterior', () {
    final JornadasSemana s = JornadasSemana.calcular(<RegistroHorarioEntity>[
      _f('entrada', DateTime(2026, 12, 6, 22)),
      _f('salida', DateTime(2026, 12, 7, 6)),
    ], ahora);

    expect(s.jornadas, isEmpty);
    expect(s.horasSemana, Duration.zero);
  });

  test('una salida sin entrada previa se ignora', () {
    final JornadasSemana s = JornadasSemana.calcular(<RegistroHorarioEntity>[
      _f('salida', DateTime(2026, 12, 7, 6)),
    ], ahora);

    expect(s.jornadas, isEmpty);
  });

  test('formatHorasMinutos', () {
    expect(formatHorasMinutos(const Duration(hours: 8, minutes: 5)), '8h 05m');
    expect(formatHorasMinutos(const Duration(minutes: -3)), '0h 00m');
  });
}
