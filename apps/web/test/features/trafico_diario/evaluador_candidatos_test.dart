import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/candidato_evaluado.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/evaluador_candidatos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _dia = DateTime(2026, 11, 25);

TrasladoEntity _t(
  String id,
  int hora, {
  int minuto = 0,
  String tipo = 'ida',
  String? conductor,
  String? servicio,
  String paciente = 'p1',
  bool camilla = false,
  String estado = 'pendiente',
}) {
  return TrasladoEntity(
    id: id,
    idServicio: servicio,
    idPaciente: paciente,
    tipoTraslado: tipo,
    fecha: _dia,
    horaProgramada: DateTime(2026, 11, 25, hora, minuto),
    estado: estado,
    idPersonalConductor: conductor,
    requiereCamilla: camilla,
  );
}

RecursoTurno _r(String id, {int? camillas = 1, int inicio = 8, int fin = 15}) => RecursoTurno(
  idConductor: id,
  nombreConductor: id.toUpperCase(),
  idVehiculo: 'v-$id',
  matricula: 'M-$id',
  capacidadCamilla: camillas,
  inicio: DateTime(2026, 11, 25, inicio),
  fin: DateTime(2026, 11, 25, fin),
);

CandidatoEvaluado _de(EvaluacionAsignacion e, String id) =>
    e.candidatos.firstWhere((CandidatoEvaluado c) => c.idConductor == id);

void main() {
  test('vehículo sin camilla es no apto si el paciente la necesita', () {
    final TrasladoEntity t = _t('t1', 9, camilla: true);
    final EvaluacionAsignacion e = EvaluadorCandidatos(objetivos: <TrasladoEntity>[t], traslados: <TrasladoEntity>[t])
        .evaluar(<RecursoTurno>[_r('a', camillas: 0), _r('b')]);
    expect(_de(e, 'a').nivel, NivelCandidato.noApto);
    expect(_de(e, 'a').seleccionable, isFalse);
    expect(e.candidatos.first.idConductor, 'b');
  });

  test('fuera de turno y solape dan avisos', () {
    final TrasladoEntity t = _t('t1', 9);
    final EvaluacionAsignacion e = EvaluadorCandidatos(
      objetivos: <TrasladoEntity>[t],
      traslados: <TrasladoEntity>[t, _t('ocupado', 9, minuto: 20, conductor: 'b', estado: 'asignado')],
    ).evaluar(<RecursoTurno>[_r('a', inicio: 14, fin: 22), _r('b'), _r('c')]);
    expect(_de(e, 'a').nivel, NivelCandidato.conAvisos);
    expect(_de(e, 'a').avisos.single, contains('Fuera de su turno'));
    expect(_de(e, 'b').avisos.single, contains('09:20'));
    expect(_de(e, 'c').nivel, NivelCandidato.recomendado);
  });

  test('recomienda a quien lleva la pareja y sugiere asignar la pareja libre', () {
    final TrasladoEntity ida = _t('ida', 9, servicio: 's1');
    final TrasladoEntity vuelta = _t('vuelta', 13, tipo: 'vuelta', servicio: 's1');
    final EvaluacionAsignacion libre = EvaluadorCandidatos(
      objetivos: <TrasladoEntity>[ida],
      traslados: <TrasladoEntity>[ida, vuelta],
    ).evaluar(<RecursoTurno>[_r('a')]);
    expect(libre.parejaSugerida?.id, 'vuelta');

    final TrasladoEntity vueltaAsignada = _t('vuelta', 13, tipo: 'vuelta', servicio: 's1', conductor: 'b');
    final EvaluacionAsignacion e = EvaluadorCandidatos(
      objetivos: <TrasladoEntity>[ida],
      traslados: <TrasladoEntity>[ida, vueltaAsignada],
    ).evaluar(<RecursoTurno>[_r('a'), _r('b')]);
    expect(e.parejaSugerida, isNull);
    expect(e.candidatos.first.idConductor, 'b');
    expect(_de(e, 'b').aFavor.first, contains('vuelta'));
  });

  test('continuidad: termina en la localidad de recogida', () {
    final TrasladoEntity t = _t('t1', 11);
    final TrasladoEntity previo = _t('previo', 10, conductor: 'a', paciente: 'p2');
    final EvaluacionAsignacion e = EvaluadorCandidatos(
      objetivos: <TrasladoEntity>[t],
      traslados: <TrasladoEntity>[t, previo],
      localidadOrigen: (TrasladoEntity x) => x.id == 't1' ? 'BARBATE' : 'CÁDIZ',
      localidadDestino: (TrasladoEntity x) => x.id == 'previo' ? 'BARBATE' : 'PUERTO REAL',
    ).evaluar(<RecursoTurno>[_r('a'), _r('b')]);
    expect(_de(e, 'a').nivel, NivelCandidato.recomendado);
    expect(_de(e, 'a').aFavor.first, 'Termina en BARBATE a las 10:45');
  });

  test('avisa si los traslados seleccionados se solapan entre sí', () {
    final List<TrasladoEntity> objetivos = <TrasladoEntity>[_t('x', 9), _t('y', 9, minuto: 15, paciente: 'p2')];
    final EvaluacionAsignacion e = EvaluadorCandidatos(objetivos: objetivos, traslados: objetivos)
        .evaluar(<RecursoTurno>[_r('a')]);
    expect(e.avisosGenerales, isNotEmpty);
  });
}
