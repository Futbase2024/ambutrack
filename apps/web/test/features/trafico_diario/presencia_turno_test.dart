import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/fichajes_turno_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime dia = DateTime(2026, 12, 4);
  final DateTime inicio = DateTime(2026, 12, 4, 7);
  final DateTime fin = DateTime(2026, 12, 4, 15);

  PresenciaTurno calcular(DateTime ahora, {FichajeTurno? fichaje}) =>
      PresenciaTurno.calcular(inicioTurno: inicio, finTurno: fin, fichaje: fichaje, ahora: ahora);

  group('PresenciaTurno.calcular', () {
    test('sin fichar antes de la hora (y dentro de la tolerancia)', () {
      expect(calcular(DateTime(2026, 12, 4, 6, 30)).estado, EstadoPresencia.sinFichar);
      expect(calcular(DateTime(2026, 12, 4, 7, 4)).estado, EstadoPresencia.sinFichar);
    });

    test('retraso con minutos cuando pasa la tolerancia', () {
      final PresenciaTurno p = calcular(DateTime(2026, 12, 4, 7, 20));
      expect(p.estado, EstadoPresencia.retraso);
      expect(p.minutosRetraso, 20);
    });

    test('no fichó si el turno ya terminó', () {
      expect(calcular(DateTime(2026, 12, 4, 16)).estado, EstadoPresencia.noFicho);
    });

    test('en turno con la hora de entrada (no_requiere / aprobado / sin inicio de app)', () {
      final DateTime entrada = DateTime(2026, 12, 4, 6, 58);
      for (final String? v in <String?>['no_requiere', 'aprobado', null]) {
        final PresenciaTurno p = calcular(
          DateTime(2026, 12, 4, 9),
          fichaje: FichajeTurno(entrada: entrada, estadoValidacion: v),
        );
        expect(p.estado, EstadoPresencia.enTurno);
        expect(p.hora, entrada);
      }
    });

    test('pendiente de validar y rechazado', () {
      final DateTime e = DateTime(2026, 12, 4, 7);
      expect(
        calcular(e, fichaje: FichajeTurno(entrada: e, estadoValidacion: 'pendiente')).estado,
        EstadoPresencia.pendienteValidar,
      );
      expect(
        calcular(e, fichaje: FichajeTurno(entrada: e, estadoValidacion: 'rechazado')).estado,
        EstadoPresencia.rechazado,
      );
    });

    test('terminado con la salida o el fin de turno (el primero)', () {
      final PresenciaTurno p = calcular(
        DateTime(2026, 12, 4, 16),
        fichaje: FichajeTurno(
          entrada: DateTime(2026, 12, 4, 7),
          salida: DateTime(2026, 12, 4, 15, 4),
          finTurno: DateTime(2026, 12, 4, 15, 10),
        ),
      );
      expect(p.estado, EstadoPresencia.terminado);
      expect(p.hora, DateTime(2026, 12, 4, 15, 4));
    });

    test('orden: en turno antes que terminado', () {
      expect(EstadoPresencia.enTurno.prioridad, lessThan(EstadoPresencia.terminado.prioridad));
      expect(EstadoPresencia.retraso.prioridad, lessThan(EstadoPresencia.sinFichar.prioridad));
    });
  });

  group('FichajesTurnoLoader.emparejar', () {
    final RecursoTurno recurso = RecursoTurno(
      idConductor: 'c1',
      nombreConductor: 'MARÍA',
      idVehiculo: 'v1',
      matricula: '0538MYC',
      inicio: inicio,
      fin: fin,
    );

    Map<String, dynamic> reg(String id, String tipo, DateTime h) => <String, dynamic>{
      'id': id,
      'personal_id': 'c1',
      'tipo': tipo,
      'fecha_hora': h.toUtc().toIso8601String(),
    };

    test('ignora la entrada del día anterior y empareja la salida', () {
      final FichajeTurno? f = FichajesTurnoLoader.emparejar(
        recurso: recurso,
        dia: dia,
        registros: <Map<String, dynamic>>[
          reg('ayer', 'entrada', DateTime(2026, 12, 3, 7)),
          reg('ayer_s', 'salida', DateTime(2026, 12, 3, 15)),
          reg('hoy', 'entrada', DateTime(2026, 12, 4, 6, 38)),
          reg('hoy_s', 'salida', DateTime(2026, 12, 4, 15, 2)),
        ],
        iniciosPorEntrada: <String, Map<String, dynamic>>{
          'hoy': <String, dynamic>{'estado_validacion': 'no_requiere', 'vehiculo_id': 'v2', 'vehiculo_matricula': 'X'},
        },
      );
      expect(f?.entrada, DateTime(2026, 12, 4, 6, 38));
      expect(f?.salida, DateTime(2026, 12, 4, 15, 2));
      expect(recurso.conFichaje(f).vehiculoCambiado, isTrue);
    });

    test('sin entrada en la ventana → null (no ha fichado)', () {
      final FichajeTurno? f = FichajesTurnoLoader.emparejar(
        recurso: recurso,
        dia: dia,
        registros: <Map<String, dynamic>>[reg('ayer', 'entrada', DateTime(2026, 12, 3, 7))],
        iniciosPorEntrada: const <String, Map<String, dynamic>>{},
      );
      expect(f, isNull);
    });
  });
}
