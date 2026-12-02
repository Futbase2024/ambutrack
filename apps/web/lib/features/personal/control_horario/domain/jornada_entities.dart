import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:equatable/equatable.dart';

/// Incidencias detectadas automáticamente en una jornada
enum TipoIncidenciaJornada {
  noFicho('no_ficho', 'No fichó', grave: true),
  sinSalida('sin_salida', 'Sin salida', grave: true),
  salidaSinEntrada('salida_sin_entrada', 'Salida sin entrada', grave: true),
  sinTurno('sin_turno', 'Fichó sin turno', grave: true),
  retraso('retraso', 'Retraso', grave: false),
  salidaAnticipada('salida_anticipada', 'Salida anticipada', grave: false),
  manual('manual', 'Fichaje manual', grave: false);

  const TipoIncidenciaJornada(this.valor, this.etiqueta, {required this.grave});

  /// Valor guardado en `control_horario_acciones.tipo_incidencia`
  final String valor;
  final String etiqueta;

  /// Las graves impiden calcular bien las horas y deben revisarse
  final bool grave;
}

/// Incidencia concreta de una jornada
class IncidenciaJornada extends Equatable {
  const IncidenciaJornada({required this.tipo, this.detalle, this.resolucion});

  final TipoIncidenciaJornada tipo;

  /// Texto adicional ("+45 min", "entrada 07:40"...)
  final String? detalle;

  /// Acción que la resolvió (justificada, descartada, corrección)
  final ControlHorarioAccionEntity? resolucion;

  bool get resuelta => resolucion != null || tipo == TipoIncidenciaJornada.manual;

  String get texto => detalle == null ? tipo.etiqueta : '${tipo.etiqueta} ($detalle)';

  @override
  List<Object?> get props => <Object?>[tipo, detalle, resolucion];
}

/// Tramo entrada → salida (cualquiera de los dos puede faltar)
class TramoFichaje extends Equatable {
  const TramoFichaje({this.entrada, this.salida});

  final RegistroHorarioEntity? entrada;
  final RegistroHorarioEntity? salida;

  DateTime? get inicio => entrada?.fechaHora.toLocal();
  DateTime? get fin => salida?.fechaHora.toLocal();

  bool get completo => entrada != null && salida != null;

  Duration get duracion => completo ? fin!.difference(inicio!) : Duration.zero;

  @override
  List<Object?> get props => <Object?>[entrada?.id, salida?.id];
}

/// Estado global de la jornada de un día
enum EstadoJornada {
  libre('Libre'),
  pendiente('Pendiente'),
  enCurso('Trabajando'),
  completa('Completa'),
  incompleta('Incompleta'),
  sinFichaje('Sin fichaje'),
  ausencia('Ausencia');

  const EstadoJornada(this.etiqueta);

  final String etiqueta;
}

/// Jornada de una persona en un día (planificada frente a real)
class JornadaDia extends Equatable {
  const JornadaDia({
    required this.personal,
    required this.fecha,
    required this.turnos,
    required this.tramos,
    required this.incidencias,
    required this.estado,
    required this.trabajado,
    required this.planificado,
    this.enCursoDesde,
    this.ausencia,
    this.acciones = const <ControlHorarioAccionEntity>[],
  });

  final PersonalEntity personal;
  final DateTime fecha;
  final List<TurnoEntity> turnos;
  final List<TramoFichaje> tramos;
  final List<IncidenciaJornada> incidencias;
  final EstadoJornada estado;

  /// Suma de tramos completos (más el tramo en curso si es hoy)
  final Duration trabajado;
  final Duration planificado;

  /// Entrada del tramo que sigue abierto hoy
  final DateTime? enCursoDesde;

  /// Ausencia o vacaciones aprobadas ese día
  final PeriodoIndisponibilidad? ausencia;

  /// Auditoría de la jornada (correcciones, justificaciones...)
  final List<ControlHorarioAccionEntity> acciones;

  String get id => '${personal.id}|${fecha.year}-${fecha.month}-${fecha.day}';

  DateTime? get entrada => tramos.map((TramoFichaje t) => t.inicio).whereType<DateTime>().firstOrNull;

  DateTime? get salida => tramos.map((TramoFichaje t) => t.fin).whereType<DateTime>().lastOrNull;

  DateTime? get inicioPlan => turnos.isEmpty ? null : turnos.map((TurnoEntity t) => t.inicioReal).reduce(_min);

  DateTime? get finPlan => turnos.isEmpty ? null : turnos.map((TurnoEntity t) => t.finReal).reduce(_max);

  /// Trabajado − planificado
  Duration get diferencia => trabajado - planificado;

  List<IncidenciaJornada> get pendientes => incidencias.where((IncidenciaJornada i) => !i.resuelta).toList();

  bool get tieneManual =>
      tramos.any((TramoFichaje t) => (t.entrada?.esManual ?? false) || (t.salida?.esManual ?? false));

  static DateTime _min(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
  static DateTime _max(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

  @override
  List<Object?> get props => <Object?>[
    personal.id,
    fecha,
    turnos,
    tramos,
    incidencias,
    estado,
    trabajado,
    planificado,
    ausencia,
    acciones,
  ];
}

/// Totales de una persona en el periodo
class ResumenPersona extends Equatable {
  const ResumenPersona({
    required this.personal,
    required this.diasTrabajados,
    required this.planificado,
    required this.trabajado,
    required this.extra,
    required this.deficit,
    required this.diasAusencia,
    required this.diasVacaciones,
    required this.incidenciasPendientes,
    required this.retrasos,
    required this.minutosRetraso,
    required this.jornadasConTurno,
  });

  final PersonalEntity personal;
  final int diasTrabajados;
  final Duration planificado;
  final Duration trabajado;

  /// Suma de excesos diarios sobre lo planificado
  final Duration extra;

  /// Suma de defectos diarios (incluye turnos sin fichar)
  final Duration deficit;
  final int diasAusencia;
  final int diasVacaciones;
  final int incidenciasPendientes;
  final int retrasos;
  final int minutosRetraso;
  final int jornadasConTurno;

  /// % de jornadas con turno en las que llegó a tiempo
  int get puntualidad =>
      jornadasConTurno == 0 ? 100 : (((jornadasConTurno - retrasos) * 100) / jornadasConTurno).round();

  @override
  List<Object?> get props => <Object?>[personal.id, diasTrabajados, planificado, trabajado, extra, deficit];
}

/// Resultado completo del control horario de un rango
class ControlHorarioPeriodo extends Equatable {
  const ControlHorarioPeriodo({
    required this.desde,
    required this.hasta,
    required this.jornadas,
    required this.resumenes,
  });

  final DateTime desde;
  final DateTime hasta;

  /// Jornadas con turno, fichajes o ausencia (ordenadas por fecha y nombre)
  final List<JornadaDia> jornadas;
  final List<ResumenPersona> resumenes;

  Duration get trabajado => resumenes.fold(Duration.zero, (Duration a, ResumenPersona r) => a + r.trabajado);
  Duration get planificado => resumenes.fold(Duration.zero, (Duration a, ResumenPersona r) => a + r.planificado);
  Duration get extra => resumenes.fold(Duration.zero, (Duration a, ResumenPersona r) => a + r.extra);

  int get incidenciasPendientes => jornadas.fold(0, (int a, JornadaDia j) => a + j.pendientes.length);

  List<JornadaDia> delDia(DateTime dia) => jornadas
      .where((JornadaDia j) => j.fecha.year == dia.year && j.fecha.month == dia.month && j.fecha.day == dia.day)
      .toList();

  List<JornadaDia> dePersona(String personalId) =>
      jornadas.where((JornadaDia j) => j.personal.id == personalId).toList();

  @override
  List<Object?> get props => <Object?>[desde, hasta, jornadas, resumenes];
}
