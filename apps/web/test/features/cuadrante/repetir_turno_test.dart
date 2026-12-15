import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter_test/flutter_test.dart';

/// Diciembre 2026: el 1 es martes; 5-6, 12-13, 19-20, 26-27 son fin de semana
TurnoEntity _turno({
  String id = 'origen',
  String persona = 'p1',
  required DateTime dia,
  String inicio = '06:00',
  String fin = '14:00',
  String? vehiculo,
  bool activo = true,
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
    activo: activo,
  );
}

ExcepcionFestivoEntity _festivo(String nombre, DateTime fecha, {String tipo = 'FESTIVO', bool activo = true}) {
  final DateTime ahora = DateTime(2026);
  return ExcepcionFestivoEntity(
    id: nombre,
    nombre: nombre,
    fecha: fecha,
    tipo: tipo,
    activo: activo,
    createdAt: ahora,
    updatedAt: ahora,
  );
}

PlanRepeticion _plan({
  required TurnoEntity origen,
  DateTime? desde,
  DateTime? hasta,
  Set<int> dias = OpcionesRepeticion.laborables,
  bool saltarFestivos = true,
  List<ExcepcionFestivoEntity> festivos = const <ExcepcionFestivoEntity>[],
  List<TurnoEntity> turnosMes = const <TurnoEntity>[],
  List<PeriodoIndisponibilidad> ausencias = const <PeriodoIndisponibilidad>[],
}) {
  return RepetirTurno.planificar(
    origen: origen,
    opciones: OpcionesRepeticion(
      desde: desde ?? DateTime(2026, 12),
      hasta: hasta ?? DateTime(2026, 12, 31),
      diasSemana: dias,
      saltarFestivos: saltarFestivos,
    ),
    festivos: festivos,
    turnosRango: turnosMes,
    ausencias: ausencias,
  );
}

List<int> _dias(PlanRepeticion p) => p.turnos.map((TurnoEntity t) => t.fechaInicio.toLocal().day).toList();

void main() {
  final TurnoEntity origen = _turno(dia: DateTime(2026, 12, 14));

  group('RepetirTurno.planificar', () {
    test('solo lunes a viernes del mes, sin el día de origen', () {
      final PlanRepeticion p = _plan(origen: origen);
      expect(_dias(p), <int>[1, 2, 3, 4, 7, 8, 9, 10, 11, 15, 16, 17, 18, 21, 22, 23, 24, 25, 28, 29, 30, 31]);
      expect(p.turnos.every((TurnoEntity t) => t.fechaInicio.toLocal().weekday <= DateTime.friday), isTrue);
    });

    test('empieza en la fecha "desde" (no rellena días pasados)', () {
      final PlanRepeticion p = _plan(origen: origen, desde: DateTime(2026, 12, 15, 9, 30));
      expect(_dias(p).first, 15);
      expect(_dias(p), isNot(contains(11)));
    });

    test('salta festivos activos y los informa; ignora inactivos y excepciones que no son festivo', () {
      final PlanRepeticion p = _plan(
        origen: origen,
        desde: DateTime(2026, 12, 15),
        festivos: <ExcepcionFestivoEntity>[
          _festivo('Navidad', DateTime(2026, 12, 25)),
          _festivo('Inactivo', DateTime(2026, 12, 22), activo: false),
          _festivo('Especial', DateTime(2026, 12, 23), tipo: 'ESPECIAL'),
        ],
      );
      expect(_dias(p), isNot(contains(25)));
      expect(_dias(p), containsAll(<int>[22, 23]));
      expect(p.festivos, <String>['25/12 Navidad']);
    });

    test('salta días en que la persona ya tiene turno activo', () {
      final PlanRepeticion p = _plan(
        origen: origen,
        desde: DateTime(2026, 12, 15),
        turnosMes: <TurnoEntity>[
          _turno(id: 'a', dia: DateTime(2026, 12, 16)),
          _turno(id: 'b', dia: DateTime(2026, 12, 17), activo: false),
          _turno(id: 'c', persona: 'otra', dia: DateTime(2026, 12, 18)),
        ],
      );
      expect(_dias(p), isNot(contains(16)));
      expect(_dias(p), containsAll(<int>[17, 18]));
      expect(p.ocupados, 1);
    });

    test('salta días con ausencia o vacaciones de la persona', () {
      final PlanRepeticion p = _plan(
        origen: origen,
        desde: DateTime(2026, 12, 15),
        ausencias: <PeriodoIndisponibilidad>[
          PeriodoIndisponibilidad(
            idPersonal: 'p1',
            fechaInicio: DateTime(2026, 12, 21),
            fechaFin: DateTime(2026, 12, 23),
            motivo: 'vacaciones',
            esVacaciones: true,
          ),
          PeriodoIndisponibilidad(
            idPersonal: 'otra',
            fechaInicio: DateTime(2026, 12, 28),
            fechaFin: DateTime(2026, 12, 28),
            motivo: 'baja',
          ),
        ],
      );
      expect(_dias(p), isNot(anyOf(contains(21), contains(22), contains(23))));
      expect(_dias(p), contains(28));
      expect(p.ausencias, 3);
    });

    test('copia el vehículo salvo que otra persona lo lleve a esa hora', () {
      final TurnoEntity conVehiculo = _turno(dia: DateTime(2026, 12, 14), vehiculo: 'v1');
      final PlanRepeticion p = _plan(
        origen: conVehiculo,
        desde: DateTime(2026, 12, 15),
        turnosMes: <TurnoEntity>[
          _turno(id: 'x', persona: 'otra', dia: DateTime(2026, 12, 16), vehiculo: 'v1'),
          // Otro horario sin solape: no es conflicto
          _turno(id: 'y', persona: 'otra', dia: DateTime(2026, 12, 17), inicio: '14:00', fin: '22:00', vehiculo: 'v1'),
        ],
      );
      final Map<int, String?> vehiculoPorDia = <int, String?>{
        for (final TurnoEntity t in p.turnos) t.fechaInicio.toLocal().day: t.idVehiculo,
      };
      expect(vehiculoPorDia[15], 'v1');
      expect(vehiculoPorDia[16], isNull);
      expect(vehiculoPorDia[17], 'v1');
      expect(p.sinVehiculo, 1);
    });

    test('los turnos nuevos conservan horario y datos y tienen id propio', () {
      final PlanRepeticion p = _plan(origen: origen, desde: DateTime(2026, 12, 15));
      final TurnoEntity t = p.turnos.first;
      expect(t.id, isNot('origen'));
      expect(p.turnos.map((TurnoEntity t) => t.id).toSet().length, p.turnos.length);
      expect(t.idPersonal, 'p1');
      expect(t.horaInicio, '06:00');
      expect(t.horaFin, '14:00');
      expect(t.inicioReal, DateTime(2026, 12, 15, 6));
    });

    test('turno nocturno termina al día siguiente', () {
      final TurnoEntity noche = _turno(dia: DateTime(2026, 12, 14), inicio: '22:00', fin: '06:00');
      final TurnoEntity t = _plan(origen: noche, desde: DateTime(2026, 12, 15)).turnos.first;
      expect(t.finReal, DateTime(2026, 12, 16, 6));
    });

    test('solo los días de la semana elegidos, incluidos fines de semana', () {
      final PlanRepeticion p = _plan(
        origen: origen,
        desde: DateTime(2026, 12, 15),
        dias: <int>{DateTime.monday, DateTime.saturday},
      );
      expect(_dias(p), <int>[19, 21, 26, 28]);
    });

    test('sin saltar festivos se crea también el festivo', () {
      final PlanRepeticion p = _plan(
        origen: origen,
        desde: DateTime(2026, 12, 24),
        hasta: DateTime(2026, 12, 25),
        saltarFestivos: false,
        festivos: <ExcepcionFestivoEntity>[_festivo('Navidad', DateTime(2026, 12, 25))],
      );
      expect(_dias(p), <int>[24, 25]);
      expect(p.festivos, isEmpty);
    });

    test('el rango puede cruzar de mes', () {
      final PlanRepeticion p = _plan(origen: origen, desde: DateTime(2026, 12, 30), hasta: DateTime(2027, 1, 5));
      expect(
        p.turnos.map((TurnoEntity t) => t.inicioReal).toList(),
        <DateTime>[
          DateTime(2026, 12, 30, 6),
          DateTime(2026, 12, 31, 6),
          DateTime(2027, 1, 1, 6),
          DateTime(2027, 1, 4, 6),
          DateTime(2027, 1, 5, 6),
        ],
      );
    });
  });

  group('Puesto del turno', () {
    test('las copias conservan el puesto del turno original', () {
      final TurnoEntity jefe = _turno(dia: DateTime(2026, 12)).copyWith(idPuesto: 'puesto-trafico');
      final TurnoEntity copia = RepetirTurno.copiaEn(jefe, DateTime(2026, 12, 2), const <TurnoEntity>[]);
      expect(copia.idPuesto, 'puesto-trafico');
      expect(copia.id, isNot(jefe.id));
    });

    test('la sugerencia habitual distingue el puesto', () {
      final TurnoEntity base = _turno(dia: DateTime(2026, 12));
      final SugerenciaTurno a = SugerenciaTurno.desde(base.copyWith(idPuesto: 'trafico'));
      final SugerenciaTurno b = SugerenciaTurno.desde(base.copyWith(idPuesto: 'admin'));
      expect(a.idPuesto, 'trafico');
      expect(a.huella, isNot(b.huella));
      expect(a.conVehiculoOcupado(ocupado: true).idPuesto, 'trafico');
    });
  });

  group('OpcionesRepeticion', () {
    test('por defecto: desde hoy hasta fin del mes del turno, lunes a viernes', () {
      final OpcionesRepeticion o = OpcionesRepeticion.porDefecto(origen, DateTime(2026, 12, 15, 10));
      expect(o.desde, DateTime(2026, 12, 15));
      expect(o.hasta, DateTime(2026, 12, 31));
      expect(o.diasSemana, OpcionesRepeticion.laborables);
      expect(o.saltarFestivos, isTrue);
      expect(o.error, isNull);
    });

    test('si el mes del turno aún no ha empezado, desde el día 1', () {
      final TurnoEntity febrero = _turno(dia: DateTime(2027, 2, 10));
      final OpcionesRepeticion o = OpcionesRepeticion.porDefecto(febrero, DateTime(2026, 12, 15));
      expect(o.desde, DateTime(2027, 2));
      expect(o.hasta, DateTime(2027, 2, 28));
    });

    test('valida días vacíos, rango invertido y rango demasiado largo', () {
      final DateTime d = DateTime(2026, 12);
      expect(OpcionesRepeticion(desde: d, hasta: d, diasSemana: const <int>{}).error, isNotNull);
      expect(OpcionesRepeticion(desde: d, hasta: DateTime(2026, 11, 30)).error, isNotNull);
      expect(OpcionesRepeticion(desde: d, hasta: DateTime(2027, 3, 3)).error, isNotNull);
      expect(OpcionesRepeticion(desde: d, hasta: DateTime(2027, 3, 2)).error, isNull);
    });
  });
}
