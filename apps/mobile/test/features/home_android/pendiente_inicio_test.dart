import 'package:ambutrack_mobile/features/home_android/presentation/models/home_datos_turno.dart';
import 'package:ambutrack_mobile/features/home_android/presentation/models/pendiente_inicio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime ahora = DateTime(2026, 12, 14, 9, 30);

  List<TipoPendienteInicio> tipos(HomeDatosTurno turno, {bool? checklist = true, bool oficina = false}) =>
      PendienteInicio.calcular(turno: turno, checklistHecho: checklist, oficina: oficina, ahora: ahora)
          .map((PendienteInicio p) => p.tipo)
          .toList();

  group('PendienteInicio.calcular', () {
    test('sin turno → solo turno sin iniciar', () {
      expect(tipos(const HomeDatosTurno(activo: false), checklist: false),
          <TipoPendienteInicio>[TipoPendienteInicio.turnoSinIniciar]);
    });

    test('turno de hoy con checklist hecho → nada pendiente', () {
      final HomeDatosTurno turno = HomeDatosTurno(activo: true, entrada: DateTime(2026, 12, 14, 7));
      expect(tipos(turno), isEmpty);
    });

    test('turno de hoy sin checklist → checklist pre-servicio', () {
      final HomeDatosTurno turno = HomeDatosTurno(activo: true, entrada: DateTime(2026, 12, 14, 7));
      expect(tipos(turno, checklist: false), <TipoPendienteInicio>[TipoPendienteInicio.checklistPreServicio]);
    });

    test('checklist desconocido (null) u oficina → no avisa', () {
      final HomeDatosTurno turno = HomeDatosTurno(activo: true, entrada: DateTime(2026, 12, 14, 7));
      expect(tipos(turno, checklist: null), isEmpty);
      expect(tipos(turno, checklist: false, oficina: true), isEmpty);
    });

    test('entrada de ayer y salida prevista pasada → turno sin cerrar (tapa el checklist)', () {
      final HomeDatosTurno turno = HomeDatosTurno(
        activo: true,
        entrada: DateTime(2026, 12, 13, 18, 51),
        finPrevisto: DateTime(2026, 12, 13, 19),
      );
      final List<PendienteInicio> p =
          PendienteInicio.calcular(turno: turno, checklistHecho: false, oficina: false, ahora: ahora);
      expect(p.map((PendienteInicio e) => e.tipo), <TipoPendienteInicio>[TipoPendienteInicio.turnoSinCerrar]);
      expect(p.single.titulo, 'Turno del 13/12 sin cerrar');
    });

    test('turno de noche aún en curso (salida prevista futura) → no es sin cerrar', () {
      final HomeDatosTurno turno = HomeDatosTurno(
        activo: true,
        entrada: DateTime(2026, 12, 13, 19),
        finPrevisto: DateTime(2026, 12, 14, 10),
      );
      expect(tipos(turno), isEmpty);
    });

    test('turno de hoy pasado de hora → turno excedido (tapa el checklist)', () {
      final HomeDatosTurno turno = HomeDatosTurno(
        activo: true,
        entrada: DateTime(2026, 12, 14, 0, 45),
        finPrevisto: DateTime(2026, 12, 14, 7),
      );
      final List<PendienteInicio> p =
          PendienteInicio.calcular(turno: turno, checklistHecho: false, oficina: false, ahora: ahora);
      expect(p.map((PendienteInicio e) => e.tipo), <TipoPendienteInicio>[TipoPendienteInicio.turnoExcedido]);
      expect(p.single.titulo, 'Tu turno terminó a las 07:00');
      expect(p.single.detalle, startsWith('Llevas 2 h 30 min fuera de horario.'));
    });

    test('turno de hoy aún dentro de horario → no está excedido', () {
      final HomeDatosTurno turno = HomeDatosTurno(
        activo: true,
        entrada: DateTime(2026, 12, 14, 7),
        finPrevisto: DateTime(2026, 12, 14, 15),
      );
      expect(turno.minutosExcedido(ahora), isNull);
      expect(tipos(turno), isEmpty);
    });

    test('entrada de días atrás sin salida prevista → turno sin cerrar', () {
      final HomeDatosTurno turno = HomeDatosTurno(activo: true, entrada: DateTime(2026, 12, 11, 7, 42));
      expect(tipos(turno), <TipoPendienteInicio>[TipoPendienteInicio.turnoSinCerrar]);
    });
  });
}
