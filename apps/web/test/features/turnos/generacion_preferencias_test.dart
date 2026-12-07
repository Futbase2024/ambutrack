import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/turnos/data/services/generacion_automatica_service_impl.dart';
import 'package:ambutrack_web/features/turnos/domain/entities/configuracion_generacion_entity.dart';
import 'package:ambutrack_web/features/turnos/domain/entities/resultado_generacion_entity.dart';
import 'package:ambutrack_web/features/turnos/domain/services/preferencias_turno_evaluator.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter_test/flutter_test.dart';

ConfiguracionGeneracionEntity _config({bool respetar = true}) => ConfiguracionGeneracionEntity(
      id: 'c',
      nombre: 'test',
      descripcion: null,
      horasMaximasSemanales: 40,
      horasMaximasMensuales: 160,
      horasMinimasDescansoEntreTurnos: 12,
      diasDescansoSemanal: 1,
      rotacionEquitativa: true,
      respetarPreferencias: respetar,
      activo: true,
    );

final List<PersonalEntity> _personal = <PersonalEntity>[
  for (final (String id, String nombre) in <(String, String)>[('a', 'ANA'), ('b', 'BEA'), ('c', 'CARLOS')])
    PersonalEntity(id: id, nombre: nombre, apellidos: id.toUpperCase(), createdAt: DateTime(2026)),
];

/// Lunes
final DateTime _dia = DateTime(2026, 12, 7);

Future<ResultadoGeneracionEntity> _generar(List<PreferenciaTurnoEntity> prefs, {bool respetar = true}) {
  return GeneracionAutomaticaServiceImpl().generarCuadrante(
    fechaInicio: _dia,
    fechaFin: _dia,
    personal: _personal,
    configuracion: _config(respetar: respetar),
    preferencias: prefs,
    turnosExistentes: <TurnoEntity>[],
    indisponibilidades: const <PeriodoIndisponibilidad>[],
  );
}

Map<TipoTurno, String> _asignacion(ResultadoGeneracionEntity r) => <TipoTurno, String>{
      for (final TurnoEntity t in r.turnosGenerados) t.tipoTurno: t.idPersonal,
    };

void main() {
  group('generación con preferencias', () {
    test('sin preferencias mantiene la rotación', () async {
      final ResultadoGeneracionEntity r = await _generar(const <PreferenciaTurnoEntity>[]);
      expect(_asignacion(r), <TipoTurno, String>{TipoTurno.manana: 'a', TipoTurno.tarde: 'b', TipoTurno.noche: 'c'});
      expect(r.advertencias, isEmpty);
    });

    test('horarios: la mañana empieza ese día y la noche acaba al siguiente', () async {
      final ResultadoGeneracionEntity r = await _generar(const <PreferenciaTurnoEntity>[]);
      final Map<TipoTurno, TurnoEntity> t = <TipoTurno, TurnoEntity>{
        for (final TurnoEntity x in r.turnosGenerados) x.tipoTurno: x,
      };
      expect(t[TipoTurno.manana]!.fechaInicio, DateTime(2026, 12, 7, 7));
      expect(t[TipoTurno.manana]!.fechaFin, DateTime(2026, 12, 7, 15));
      expect(t[TipoTurno.noche]!.fechaInicio, DateTime(2026, 12, 7, 23));
      expect(t[TipoTurno.noche]!.fechaFin, DateTime(2026, 12, 8, 7));
    });

    test('quien prefiere la noche se reserva para la noche', () async {
      final ResultadoGeneracionEntity r = await _generar(const <PreferenciaTurnoEntity>[
        PreferenciaTurnoEntity(personalId: 'a', tipoTurnoPreferido: TipoTurno.noche),
      ]);
      expect(_asignacion(r), <TipoTurno, String>{TipoTurno.manana: 'b', TipoTurno.tarde: 'c', TipoTurno.noche: 'a'});
      expect(r.advertencias, isEmpty);
    });

    test('si nadie cumple, asigna igualmente y avisa', () async {
      final ResultadoGeneracionEntity r = await _generar(const <PreferenciaTurnoEntity>[
        PreferenciaTurnoEntity(personalId: 'a', diasSemanaPreferidos: <int>[6, 7]),
        PreferenciaTurnoEntity(personalId: 'b', diasSemanaPreferidos: <int>[6, 7]),
        PreferenciaTurnoEntity(personalId: 'c', diasSemanaPreferidos: <int>[6, 7]),
      ]);
      expect(r.turnosGenerados, hasLength(3));
      expect(r.advertencias, hasLength(3));
      expect(r.advertencias.first.mensaje, contains('lunes no es uno de sus días preferidos'));
    });

    test('las preferencias inactivas o con la opción apagada se ignoran', () async {
      const List<PreferenciaTurnoEntity> prefs = <PreferenciaTurnoEntity>[
        PreferenciaTurnoEntity(personalId: 'a', tipoTurnoPreferido: TipoTurno.noche),
      ];
      final ResultadoGeneracionEntity apagada = await _generar(prefs, respetar: false);
      expect(_asignacion(apagada)[TipoTurno.manana], 'a');

      final ResultadoGeneracionEntity inactiva = await _generar(<PreferenciaTurnoEntity>[
        prefs.first.copyWith(activo: false),
      ]);
      expect(_asignacion(inactiva)[TipoTurno.manana], 'a');
    });
  });

  group('PreferenciasTurnoEvaluator', () {
    TurnoEntity turno(DateTime inicio, int horas) => TurnoEntity(
          id: 't',
          idPersonal: 'a',
          nombrePersonal: '',
          tipoTurno: TipoTurno.manana,
          fechaInicio: inicio,
          fechaFin: inicio.add(Duration(hours: horas)),
          horaInicio: '07:00',
          horaFin: '15:00',
        );

    test('tope semanal propio', () {
      final List<TurnoEntity> previos = <TurnoEntity>[
        turno(DateTime(2026, 12, 7, 7), 8),
        turno(DateTime(2026, 12, 8, 7), 8),
        turno(DateTime(2026, 11, 30, 7), 8), // semana anterior: no cuenta
      ];
      final List<String> motivos = PreferenciasTurnoEvaluator.incumplimientos(
        pref: const PreferenciaTurnoEntity(personalId: 'a', horasMaximasSemanales: 20),
        turno: turno(DateTime(2026, 12, 9, 7), 8),
        turnosPersona: previos,
      );
      expect(motivos, <String>['supera su tope de 20 h semanales (24 h)']);
    });

    test('sin preferencia no hay incumplimientos', () {
      expect(
        PreferenciasTurnoEvaluator.incumplimientos(
          pref: null,
          turno: turno(DateTime(2026, 12, 9, 7), 8),
          turnosPersona: const <TurnoEntity>[],
        ),
        isEmpty,
      );
    });
  });
}
