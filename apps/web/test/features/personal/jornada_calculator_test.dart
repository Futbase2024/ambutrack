import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_calculator.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _lunes = DateTime(2026, 11, 23);

PersonalEntity _persona(String id) =>
    PersonalEntity(id: id, nombre: 'PERSONA', apellidos: id.toUpperCase(), createdAt: DateTime(2025));

TurnoEntity _turno(String persona, DateTime dia, {int inicio = 7, int fin = 15}) => TurnoEntity(
  id: 't-$persona-${dia.day}',
  idPersonal: persona,
  nombrePersonal: persona,
  tipoTurno: TipoTurno.manana,
  fechaInicio: DateTime(dia.year, dia.month, dia.day, inicio),
  fechaFin: DateTime(dia.year, dia.month, dia.day, fin),
  horaInicio: '${inicio.toString().padLeft(2, '0')}:00',
  horaFin: '${fin.toString().padLeft(2, '0')}:00',
);

int _n = 0;
RegistroHorarioEntity _fichaje(String persona, String tipo, DateTime cuando, {bool manual = false}) =>
    RegistroHorarioEntity(
      id: 'f${_n++}',
      createdAt: cuando,
      updatedAt: cuando,
      personalId: persona,
      tipo: tipo,
      fechaHora: cuando,
      esManual: manual,
    );

DateTime _h(DateTime dia, int h, [int m = 0]) => DateTime(dia.year, dia.month, dia.day, h, m);

ControlHorarioPeriodo _calcular({
  List<TurnoEntity> turnos = const <TurnoEntity>[],
  List<RegistroHorarioEntity> fichajes = const <RegistroHorarioEntity>[],
  List<PeriodoIndisponibilidad> periodos = const <PeriodoIndisponibilidad>[],
  List<ControlHorarioAccionEntity> acciones = const <ControlHorarioAccionEntity>[],
  DateTime? hasta,
  DateTime? ahora,
}) {
  return JornadaCalculator.calcular(
    JornadaInput(
      desde: _lunes,
      hasta: hasta ?? _lunes,
      personal: <PersonalEntity>[_persona('a'), _persona('b')],
      turnos: turnos,
      fichajes: fichajes,
      periodos: periodos,
      acciones: acciones,
      ahora: ahora ?? DateTime(2026, 12),
    ),
  );
}

void main() {
  group('JornadaCalculator', () {
    test('jornada completa con 10 min extra y sin incidencias', () {
      final JornadaDia j = _calcular(
        turnos: <TurnoEntity>[_turno('a', _lunes)],
        fichajes: <RegistroHorarioEntity>[
          _fichaje('a', 'entrada', _h(_lunes, 7, 5)),
          _fichaje('a', 'salida', _h(_lunes, 15, 15)),
        ],
      ).jornadas.single;
      expect(j.estado, EstadoJornada.completa);
      expect(j.trabajado, const Duration(hours: 8, minutes: 10));
      expect(j.diferencia, const Duration(minutes: 10));
      expect(j.incidencias, isEmpty);
    });

    test('detecta retraso, sin salida, no fichó y fichaje sin turno', () {
      final ControlHorarioPeriodo p = _calcular(
        hasta: _lunes.add(const Duration(days: 1)),
        turnos: <TurnoEntity>[_turno('a', _lunes), _turno('b', _lunes)],
        fichajes: <RegistroHorarioEntity>[
          _fichaje('a', 'entrada', _h(_lunes, 7, 45)),
          _fichaje('b', 'entrada', _h(_lunes.add(const Duration(days: 1)), 9)),
          _fichaje('b', 'salida', _h(_lunes.add(const Duration(days: 1)), 13)),
        ],
      );
      final JornadaDia a = p.jornadas.firstWhere((JornadaDia j) => j.personal.id == 'a');
      expect(a.estado, EstadoJornada.incompleta);
      expect(
        a.incidencias.map((IncidenciaJornada i) => i.tipo),
        containsAll(<TipoIncidenciaJornada>[TipoIncidenciaJornada.sinSalida, TipoIncidenciaJornada.retraso]),
      );

      final List<JornadaDia> b = p.dePersona('b');
      expect(b.first.estado, EstadoJornada.sinFichaje);
      expect(b.first.incidencias.single.tipo, TipoIncidenciaJornada.noFicho);
      expect(b.last.incidencias.single.tipo, TipoIncidenciaJornada.sinTurno);
      expect(b.last.trabajado, const Duration(hours: 4));
    });

    test('noche: la jornada cuenta en el día en que empieza', () {
      final JornadaDia j = _calcular(
        turnos: <TurnoEntity>[_turno('a', _lunes, inicio: 23, fin: 7)],
        fichajes: <RegistroHorarioEntity>[
          _fichaje('a', 'entrada', _h(_lunes, 22, 55)),
          _fichaje('a', 'salida', _h(_lunes.add(const Duration(days: 1)), 7, 5)),
        ],
      ).jornadas.single;
      expect(j.fecha, _lunes);
      expect(j.trabajado, const Duration(hours: 8, minutes: 10));
      expect(j.planificado, const Duration(hours: 8));
      expect(j.estado, EstadoJornada.completa);
    });

    test('jornada en curso hoy no es incidencia y cuenta hasta ahora', () {
      final JornadaDia j = _calcular(
        turnos: <TurnoEntity>[_turno('a', _lunes)],
        fichajes: <RegistroHorarioEntity>[_fichaje('a', 'entrada', _h(_lunes, 7))],
        ahora: _h(_lunes, 10),
      ).jornadas.single;
      expect(j.estado, EstadoJornada.enCurso);
      expect(j.trabajado, const Duration(hours: 3));
      expect(j.pendientes, isEmpty);
    });

    test('vacaciones: sin incidencia ni déficit', () {
      final ControlHorarioPeriodo p = _calcular(
        turnos: <TurnoEntity>[_turno('a', _lunes)],
        periodos: <PeriodoIndisponibilidad>[
          PeriodoIndisponibilidad(
            idPersonal: 'a',
            fechaInicio: _lunes,
            fechaFin: _lunes,
            motivo: 'vacaciones',
            esVacaciones: true,
          ),
        ],
      );
      expect(p.jornadas.single.estado, EstadoJornada.ausencia);
      expect(p.resumenes.single.diasVacaciones, 1);
      expect(p.resumenes.single.deficit, Duration.zero);
    });

    test('una incidencia justificada deja de estar pendiente', () {
      final ControlHorarioPeriodo p = _calcular(
        turnos: <TurnoEntity>[_turno('a', _lunes)],
        acciones: <ControlHorarioAccionEntity>[
          ControlHorarioAccionEntity(
            id: 'x',
            personalId: 'a',
            fecha: _lunes,
            accion: AccionControlHorario.justificada,
            motivo: 'Cita médica',
            tipoIncidencia: TipoIncidenciaJornada.noFicho.valor,
          ),
        ],
      );
      expect(p.jornadas.single.incidencias, hasLength(1));
      expect(p.jornadas.single.pendientes, isEmpty);
      expect(p.incidenciasPendientes, 0);
    });

    test('resumen: extra, déficit y fichaje manual', () {
      final ControlHorarioPeriodo p = _calcular(
        hasta: _lunes.add(const Duration(days: 1)),
        turnos: <TurnoEntity>[_turno('a', _lunes), _turno('a', _lunes.add(const Duration(days: 1)))],
        fichajes: <RegistroHorarioEntity>[
          _fichaje('a', 'entrada', _h(_lunes, 7)),
          _fichaje('a', 'salida', _h(_lunes, 16), manual: true),
        ],
      );
      final ResumenPersona r = p.resumenes.single;
      expect(r.extra, const Duration(hours: 1));
      expect(r.deficit, const Duration(hours: 8));
      expect(r.diasTrabajados, 1);
      expect(p.jornadas.first.tieneManual, isTrue);
      expect(p.jornadas.first.pendientes, isEmpty); // manual es informativa
    });
  });
}
