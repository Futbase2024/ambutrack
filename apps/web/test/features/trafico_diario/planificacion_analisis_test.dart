import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _dia = DateTime(2026, 11, 23);

TrasladoEntity _t(
  String id,
  int hora, {
  String tipo = 'ida',
  String? conductor,
  String? servicio,
  String estado = 'pendiente',
  bool camilla = false,
  int minuto = 0,
}) {
  return TrasladoEntity(
    id: id,
    idServicio: servicio,
    idPaciente: 'p-$servicio',
    tipoTraslado: tipo,
    fecha: _dia,
    horaProgramada: DateTime(2026, 11, 23, hora, minuto),
    estado: estado,
    idPersonalConductor: conductor,
    requiereCamilla: camilla,
  );
}

void main() {
  const RecursoTurno juan = RecursoTurno(
    idConductor: 'c1',
    nombreConductor: 'JUAN',
    idVehiculo: 'v1',
    matricula: '1234ABC',
    capacidadCamilla: 0,
  );

  test('empareja la ida y la vuelta del mismo servicio y día', () {
    final PlanificacionAnalisis a = PlanificacionAnalisis(
      traslados: <TrasladoEntity>[
        _t('ida', 9, servicio: 's1'),
        _t('vuelta', 10, tipo: 'vuelta', servicio: 's1'),
        _t('sola', 12, servicio: 's2'),
      ],
      recursos: const <RecursoTurno>[],
      ahora: DateTime(2026, 11, 23, 6),
    );
    expect(a.pareja['ida']?.id, 'vuelta');
    expect(a.pareja['vuelta']?.id, 'ida');
    expect(a.pareja.containsKey('sola'), isFalse);
  });

  test('urgencia solo para traslados sin conductor según lo que falta', () {
    final PlanificacionAnalisis a = PlanificacionAnalisis(
      traslados: <TrasladoEntity>[
        _t('critica', 10, minuto: 30),
        _t('proxima', 11, minuto: 30),
        _t('lejos', 15),
        _t('asignada', 10, minuto: 30, conductor: 'c1', estado: 'asignado'),
      ],
      recursos: const <RecursoTurno>[],
      ahora: DateTime(2026, 11, 23, 10),
    );
    expect(a.urgencia(_t('critica', 10, minuto: 30)), UrgenciaTraslado.critica);
    expect(a.urgentes, <String>{'critica', 'proxima'});
    // Un día ya pasado no se marca como urgente
    final PlanificacionAnalisis ayer = PlanificacionAnalisis(
      traslados: <TrasladoEntity>[_t('viejo', 9)],
      recursos: const <RecursoTurno>[],
      ahora: DateTime(2026, 11, 24, 23),
    );
    expect(ayer.urgentes, isEmpty);
    expect(a.conteo[GrupoPlanificacion.sinAsignar], 3);
    expect(a.conteo[GrupoPlanificacion.asignados], 1);
  });

  test('avisa de solapes del mismo conductor y de vehículo sin camilla', () {
    final PlanificacionAnalisis a = PlanificacionAnalisis(
      traslados: <TrasladoEntity>[
        _t('a', 9, conductor: 'c1', estado: 'asignado'),
        _t('b', 9, minuto: 20, conductor: 'c1', estado: 'asignado'),
        _t('c', 13, conductor: 'c1', estado: 'asignado', camilla: true),
      ],
      recursos: const <RecursoTurno>[juan],
      ahora: DateTime(2026, 11, 23, 6),
    );
    expect(a.conflictos.keys.toSet(), <String>{'a', 'b', 'c'});
    expect(a.conflictos['c']!.single, contains('camilla'));
    expect(a.conflictos['a']!.single, contains('solapa'));
  });
}
