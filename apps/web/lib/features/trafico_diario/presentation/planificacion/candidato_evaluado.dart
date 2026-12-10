import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';

/// Lo bien que encaja un conductor con los traslados a asignar (en orden)
enum NivelCandidato {
  recomendado('Recomendados'),
  disponible('Disponibles'),
  conAvisos('Con avisos'),
  noApto('No aptos');

  const NivelCandidato(this.titulo);

  final String titulo;
}

/// Un conductor de turno evaluado frente a los traslados que se van a asignar
class CandidatoEvaluado {
  const CandidatoEvaluado({
    required this.recurso,
    required this.nivel,
    required this.puntuacion,
    required this.asignados,
    this.aFavor = const <String>[],
    this.avisos = const <String>[],
    this.bloqueo,
    this.esActual = false,
    this.forzarIts = false,
  });

  final RecursoTurno recurso;
  final NivelCandidato nivel;

  /// Cuanto más alta, mejor candidato (solo sirve para ordenar)
  final int puntuacion;

  /// Traslados activos que ya lleva ese día (sin contar los que se asignan), por hora
  final List<TrasladoEntity> asignados;

  /// Motivos por los que conviene (lleva la pareja, termina cerca…)
  final List<String> aFavor;

  /// Avisos que no impiden asignar (fuera de turno, solapes)
  final List<String> avisos;

  /// Motivo por el que no se puede asignar (vehículo sin camilla…)
  final String? bloqueo;

  /// Ya tiene asignados todos los traslados
  final bool esActual;

  /// El vehículo tiene la ITS bloqueante y solo se asigna si administración lo confirma
  final bool forzarIts;

  bool get seleccionable => bloqueo == null;

  String get idConductor => recurso.idConductor;
}

/// Resultado de evaluar a todos los conductores de turno
class EvaluacionAsignacion {
  const EvaluacionAsignacion({
    required this.candidatos,
    this.avisosGenerales = const <String>[],
    this.parejaSugerida,
  });

  /// Ordenados de mejor a peor
  final List<CandidatoEvaluado> candidatos;

  /// Avisos que no dependen del conductor (los traslados se solapan entre sí…)
  final List<String> avisosGenerales;

  /// Ida/vuelta del traslado que sigue sin conductor y se puede asignar a la vez
  final TrasladoEntity? parejaSugerida;
}
