import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter_test/flutter_test.dart';

final PersonalEntity _ana = PersonalEntity(id: 'a', nombre: 'ANA', apellidos: 'PÉREZ', createdAt: DateTime(2025));

TurnoEntity _turno(DateTime dia, {String persona = 'a', int inicio = 7, int fin = 15}) => TurnoEntity(
  id: 't-$persona-${dia.month}-${dia.day}',
  idPersonal: persona,
  nombrePersonal: persona,
  tipoTurno: TipoTurno.manana,
  fechaInicio: DateTime(dia.year, dia.month, dia.day, inicio),
  fechaFin: DateTime(dia.year, dia.month, dia.day, fin),
  horaInicio: '${inicio.toString().padLeft(2, '0')}:00',
  horaFin: '${fin.toString().padLeft(2, '0')}:00',
);

int _n = 0;
RegistroHorarioEntity _fichaje(String tipo, DateTime cuando) => RegistroHorarioEntity(
  id: 'f${_n++}',
  createdAt: cuando,
  updatedAt: cuando,
  personalId: 'a',
  tipo: tipo,
  fechaHora: cuando,
);

ExcepcionFestivoEntity _festivo(DateTime fecha, String nombre, {bool anual = false, String tipo = 'FESTIVO'}) =>
    ExcepcionFestivoEntity(
      id: nombre,
      nombre: nombre,
      fecha: fecha,
      tipo: tipo,
      repetirAnualmente: anual,
      activo: true,
      createdAt: DateTime(2025),
      updatedAt: DateTime(2025),
    );

Map<DateTime, DiaLaboral> _construir({
  List<TurnoEntity> turnos = const <TurnoEntity>[],
  List<RegistroHorarioEntity> fichajes = const <RegistroHorarioEntity>[],
  List<PeriodoIndisponibilidad> periodos = const <PeriodoIndisponibilidad>[],
  List<ExcepcionFestivoEntity> festivos = const <ExcepcionFestivoEntity>[],
}) {
  return CalendarioLaboralCalculator.construir(
    persona: _ana,
    anio: 2026,
    turnos: turnos,
    fichajes: fichajes,
    periodos: periodos,
    festivos: festivos,
    ahora: DateTime(2026, 12, 14, 12),
  );
}

void main() {
  group('CalendarioLaboralCalculator.construir', () {
    test('genera todos los días del año, libres por defecto', () {
      final Map<DateTime, DiaLaboral> dias = _construir();
      expect(dias.length, 365);
      expect(dias.values.every((DiaLaboral d) => d.tipo == TipoDiaLaboral.libre), isTrue);
    });

    test('día con turno y fichajes: horas planificadas y fichadas', () {
      final DateTime dia = DateTime(2026, 12, 7);
      final DiaLaboral d = _construir(
        turnos: <TurnoEntity>[_turno(dia)],
        fichajes: <RegistroHorarioEntity>[
          _fichaje('entrada', DateTime(2026, 12, 7, 7)),
          _fichaje('salida', DateTime(2026, 12, 7, 15, 30)),
        ],
      )[dia]!;
      expect(d.tipo, TipoDiaLaboral.turno);
      expect(d.planificado, const Duration(hours: 8));
      expect(d.fichado, const Duration(hours: 8, minutes: 30));
      expect(d.diferencia, const Duration(minutes: 30));
      expect(d.pendientes, isEmpty);
    });

    test('turno pasado sin fichar deja incidencia "No fichó"', () {
      final DateTime dia = DateTime(2026, 12, 3);
      final DiaLaboral d = _construir(turnos: <TurnoEntity>[_turno(dia)])[dia]!;
      expect(d.pendientes.map((IncidenciaJornada i) => i.tipo), contains(TipoIncidenciaJornada.noFicho));
    });

    test('ignora turnos de otras personas', () {
      final DateTime dia = DateTime(2026, 12, 7);
      final DiaLaboral d = _construir(turnos: <TurnoEntity>[_turno(dia, persona: 'b')])[dia]!;
      expect(d.tipo, TipoDiaLaboral.libre);
    });

    test('ausencia y vacaciones prevalecen sobre libre', () {
      final Map<DateTime, DiaLaboral> dias = _construir(
        periodos: <PeriodoIndisponibilidad>[
          PeriodoIndisponibilidad(
            idPersonal: 'a',
            fechaInicio: DateTime(2026, 3, 2),
            fechaFin: DateTime(2026, 3, 4),
            motivo: 'Baja Médica',
          ),
          PeriodoIndisponibilidad(
            idPersonal: 'a',
            fechaInicio: DateTime(2026, 8, 3),
            fechaFin: DateTime(2026, 8, 7),
            motivo: 'vacaciones',
            esVacaciones: true,
          ),
        ],
      );
      expect(dias[DateTime(2026, 3, 3)]!.tipo, TipoDiaLaboral.ausencia);
      expect(dias[DateTime(2026, 8, 5)]!.tipo, TipoDiaLaboral.vacaciones);
      expect(dias[DateTime(2026, 3, 5)]!.tipo, TipoDiaLaboral.libre);
    });

    test('festivos del año y anuales; las excepciones que no son festivo no cuentan', () {
      final Map<DateTime, DiaLaboral> dias = _construir(
        festivos: <ExcepcionFestivoEntity>[
          _festivo(DateTime(2026, 1, 6), 'Reyes'),
          _festivo(DateTime(2025, 12, 25), 'Navidad', anual: true),
          _festivo(DateTime(2025, 5, 2), 'Trabajo 2025'),
          _festivo(DateTime(2026, 7, 2), 'Cierre', tipo: 'EXCEPCION'),
        ],
      );
      expect(dias[DateTime(2026, 1, 6)]!.festivo, 'Reyes');
      expect(dias[DateTime(2026, 12, 25)]!.festivo, 'Navidad');
      expect(dias[DateTime(2026, 5, 2)]!.esFestivo, isFalse);
      expect(dias[DateTime(2026, 7, 2)]!.esFestivo, isFalse);
    });

    test('delMes devuelve los días del mes en orden', () {
      final List<DiaLaboral> febrero = CalendarioLaboralCalculator.delMes(_construir(), 2026, 2);
      expect(febrero.length, 28);
      expect(febrero.first.fecha, DateTime(2026, 2));
      expect(febrero.last.fecha, DateTime(2026, 2, 28));
    });
  });

  group('ResumenCalendario', () {
    test('cuenta días por tipo, ausencias por motivo y festivos trabajados', () {
      final List<DiaLaboral> dias = <DiaLaboral>[
        DiaLaboral(
          fecha: DateTime(2026, 12, 7),
          turnos: <TurnoEntity>[_turno(DateTime(2026, 12, 7))],
          festivo: 'Constitución',
          planificado: const Duration(hours: 8),
          fichado: const Duration(hours: 7),
        ),
        DiaLaboral(fecha: DateTime(2026, 12, 9)),
        DiaLaboral(
          fecha: DateTime(2026, 12, 10),
          ausencia: PeriodoIndisponibilidad(
            idPersonal: 'a',
            fechaInicio: DateTime(2026, 12, 10),
            fechaFin: DateTime(2026, 12, 11),
            motivo: 'Asuntos Propios',
          ),
        ),
        DiaLaboral(
          fecha: DateTime(2026, 12, 11),
          ausencia: PeriodoIndisponibilidad(
            idPersonal: 'a',
            fechaInicio: DateTime(2026, 12, 10),
            fechaFin: DateTime(2026, 12, 11),
            motivo: 'vacaciones',
            esVacaciones: true,
          ),
        ),
      ];
      final ResumenCalendario r = ResumenCalendario.de(dias, hoy: DateTime(2026, 12, 14));
      expect(r.diasTurno, 0);
      expect(r.guardias, 1);
      expect(r.diasLibres, 1);
      expect(r.diasVacaciones, 1);
      expect(r.ausenciasPorMotivo, <String, int>{'Asuntos Propios': 1});
      expect(r.diasAusencia, 1);
      expect(r.planificado, const Duration(hours: 8));
      expect(r.diferencia, const Duration(hours: -1));
    });

    test('sábados, domingos y festivos con turno son guardias', () {
      DiaLaboral dia(DateTime f, {String? festivo}) =>
          DiaLaboral(fecha: f, festivo: festivo, turnos: <TurnoEntity>[_turno(f)]);
      final List<DiaLaboral> dias = <DiaLaboral>[
        dia(DateTime(2026, 1, 5)), // lunes
        dia(DateTime(2026, 1, 6), festivo: 'Reyes'), // martes festivo
        dia(DateTime(2026, 1, 10)), // sábado
        dia(DateTime(2026, 1, 11)), // domingo
        DiaLaboral(fecha: DateTime(2026, 1, 17)), // sábado libre
      ];
      expect(dias.map((DiaLaboral d) => d.esGuardia), <bool>[false, true, true, true, false]);
      final ResumenCalendario r = ResumenCalendario.de(dias, hoy: DateTime(2026, 2));
      expect(r.diasTurno, 1);
      expect(r.guardias, 3);
      expect(r.diasLibres, 1);
    });

    test('la diferencia no cuenta los turnos de hoy en adelante', () {
      final List<DiaLaboral> dias = <DiaLaboral>[
        DiaLaboral(
          fecha: DateTime(2026, 12, 13),
          turnos: <TurnoEntity>[_turno(DateTime(2026, 12, 13))],
          planificado: const Duration(hours: 8),
          fichado: const Duration(hours: 8),
        ),
        DiaLaboral(
          fecha: DateTime(2026, 12, 20),
          turnos: <TurnoEntity>[_turno(DateTime(2026, 12, 20))],
          planificado: const Duration(hours: 8),
        ),
      ];
      final ResumenCalendario r = ResumenCalendario.de(dias, hoy: DateTime(2026, 12, 14));
      expect(r.planificado, const Duration(hours: 16));
      expect(r.diferencia, Duration.zero);
    });
  });

  group('Festivo en domingo', () {
    ExcepcionFestivoEntity santos(String ambito) => ExcepcionFestivoEntity(
      id: 'santos-$ambito',
      nombre: 'TODOS LOS SANTOS',
      fecha: DateTime(2025, 11),
      tipo: 'FESTIVO',
      repetirAnualmente: true,
      ambito: ambito,
      activo: true,
      createdAt: DateTime(2025),
      updatedAt: DateTime(2025),
    );

    test('nacional y regional pasan del domingo al lunes', () {
      for (final String ambito in <String>['NACIONAL', 'REGIONAL']) {
        final List<ExcepcionFestivoEntity> f = <ExcepcionFestivoEntity>[santos(ambito)];
        expect(CalendarioLaboralCalculator.nombreFestivo(f, DateTime(2026, 11)), isNull); // domingo
        expect(CalendarioLaboralCalculator.nombreFestivo(f, DateTime(2026, 11, 2)), 'TODOS LOS SANTOS'); // lunes
        expect(CalendarioLaboralCalculator.nombreFestivo(f, DateTime(2027, 11)), 'TODOS LOS SANTOS'); // lunes
        expect(CalendarioLaboralCalculator.nombreFestivo(f, DateTime(2027, 11, 2)), isNull);
      }
    });

    test('el local se queda en domingo', () {
      final List<ExcepcionFestivoEntity> f = <ExcepcionFestivoEntity>[santos('LOCAL')];
      expect(CalendarioLaboralCalculator.nombreFestivo(f, DateTime(2026, 11)), 'TODOS LOS SANTOS');
      expect(CalendarioLaboralCalculator.nombreFestivo(f, DateTime(2026, 11, 2)), isNull);
    });

    test('fechaEfectivaEn devuelve el día en que se disfruta', () {
      expect(santos('NACIONAL').fechaEfectivaEn(2026), DateTime(2026, 11, 2));
      expect(santos('LOCAL').fechaEfectivaEn(2026), DateTime(2026, 11));
      expect(santos('NACIONAL').fechaEfectivaEn(2027), DateTime(2027, 11));
    });
  });
}
