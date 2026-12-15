import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/copiar_semana.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter_test/flutter_test.dart';

/// Semana origen: lunes 14 a domingo 20 de diciembre de 2026
final DateTime _lunes = DateTime(2026, 12, 14);

TurnoEntity _turno(
  String id,
  DateTime dia, {
  String persona = 'p1',
  String inicio = '06:00',
  String fin = '14:00',
  String? vehiculo,
}) {
  return TurnoEntity(
    id: id,
    idPersonal: persona,
    nombrePersonal: 'PERSONA $persona',
    tipoTurno: TipoTurno.manana,
    fechaInicio: dia,
    fechaFin: dia,
    horaInicio: inicio,
    horaFin: fin,
    idVehiculo: vehiculo,
  );
}

PlanRepeticion _plan({
  required List<TurnoEntity> origen,
  List<DateTime>? destinos,
  bool saltarFestivos = true,
  List<ExcepcionFestivoEntity> festivos = const <ExcepcionFestivoEntity>[],
  List<TurnoEntity> existentes = const <TurnoEntity>[],
  List<PeriodoIndisponibilidad> ausencias = const <PeriodoIndisponibilidad>[],
}) {
  return CopiarSemana.planificar(
    lunesOrigen: _lunes,
    lunesDestino: destinos ?? <DateTime>[DateTime(2026, 12, 21)],
    turnosOrigen: origen,
    saltarFestivos: saltarFestivos,
    festivos: festivos,
    turnosDestino: existentes,
    ausencias: ausencias,
  );
}

List<DateTime> _inicios(PlanRepeticion p) => p.turnos.map((TurnoEntity t) => t.inicioReal).toList();

void main() {
  group('CopiarSemana.planificar', () {
    test('cada turno va al mismo día de la semana en cada semana destino', () {
      final PlanRepeticion p = _plan(
        origen: <TurnoEntity>[_turno('a', DateTime(2026, 12, 14)), _turno('b', DateTime(2026, 12, 19))],
        destinos: <DateTime>[DateTime(2026, 12, 21), DateTime(2027, 1, 4)],
      );
      expect(_inicios(p), <DateTime>[
        DateTime(2026, 12, 21, 6),
        DateTime(2026, 12, 26, 6),
        DateTime(2027, 1, 4, 6),
        DateTime(2027, 1, 9, 6),
      ]);
    });

    test('ignora el nocturno del domingo anterior que acaba el lunes', () {
      final PlanRepeticion p = _plan(
        origen: <TurnoEntity>[_turno('n', DateTime(2026, 12, 13), inicio: '22:00', fin: '06:00')],
      );
      expect(p.turnos, isEmpty);
    });

    test('no duplica: salta si la persona ya tiene un turno que se solapa', () {
      final PlanRepeticion p = _plan(
        origen: <TurnoEntity>[
          _turno('a', DateTime(2026, 12, 14)),
          _turno('b', DateTime(2026, 12, 15)),
        ],
        existentes: <TurnoEntity>[
          _turno('ya', DateTime(2026, 12, 21)), // mismo turno ya copiado
          _turno('tarde', DateTime(2026, 12, 22), inicio: '15:00', fin: '22:00'), // no se solapa
        ],
      );
      expect(_inicios(p), <DateTime>[DateTime(2026, 12, 22, 6)]);
      expect(p.ocupados, 1);
    });

    test('salta ausencias de la persona y festivos (si se pide), sin repetir el festivo en el resumen', () {
      final DateTime ahora = DateTime(2026);
      final ExcepcionFestivoEntity navidad = ExcepcionFestivoEntity(
        id: 'n',
        nombre: 'Navidad',
        fecha: DateTime(2026, 12, 25),
        tipo: 'FESTIVO',
        activo: true,
        createdAt: ahora,
        updatedAt: ahora,
      );
      final List<TurnoEntity> origen = <TurnoEntity>[
        _turno('a', DateTime(2026, 12, 14)),
        _turno('v1', DateTime(2026, 12, 18)),
        _turno('v2', DateTime(2026, 12, 18), persona: 'p2'),
      ];
      final List<PeriodoIndisponibilidad> ausencias = <PeriodoIndisponibilidad>[
        PeriodoIndisponibilidad(
          idPersonal: 'p1',
          fechaInicio: DateTime(2026, 12, 21),
          fechaFin: DateTime(2026, 12, 21),
          motivo: 'asuntos propios',
        ),
      ];

      final PlanRepeticion conFestivos = _plan(
        origen: origen,
        festivos: <ExcepcionFestivoEntity>[navidad],
        ausencias: ausencias,
      );
      expect(conFestivos.turnos, isEmpty);
      expect(conFestivos.ausencias, 1);
      expect(conFestivos.festivos, <String>['25/12 Navidad']);

      final PlanRepeticion sinSaltar = _plan(
        origen: origen,
        festivos: <ExcepcionFestivoEntity>[navidad],
        ausencias: ausencias,
        saltarFestivos: false,
      );
      expect(sinSaltar.turnos.length, 2);
    });

    test('vehículo que ya lleva otra persona ese día → copia sin vehículo', () {
      final PlanRepeticion p = _plan(
        origen: <TurnoEntity>[_turno('a', DateTime(2026, 12, 14), vehiculo: 'v1')],
        existentes: <TurnoEntity>[_turno('x', DateTime(2026, 12, 21), persona: 'p2', vehiculo: 'v1')],
      );
      expect(p.turnos.single.idVehiculo, isNull);
      expect(p.sinVehiculo, 1);
    });
  });
}
