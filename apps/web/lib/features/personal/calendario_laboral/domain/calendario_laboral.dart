import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_calculator.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:equatable/equatable.dart';

/// Qué ocupa un día del calendario laboral (el festivo va aparte)
enum TipoDiaLaboral {
  turno('Turno'),
  libre('Libre'),
  ausencia('Ausencia'),
  vacaciones('Vacaciones');

  const TipoDiaLaboral(this.etiqueta);

  final String etiqueta;
}

/// Un día del calendario laboral de una persona
class DiaLaboral extends Equatable {
  const DiaLaboral({
    required this.fecha,
    this.turnos = const <TurnoEntity>[],
    this.ausencia,
    this.festivo,
    this.planificado = Duration.zero,
    this.fichado = Duration.zero,
    this.estado = EstadoJornada.libre,
    this.incidencias = const <IncidenciaJornada>[],
  });

  final DateTime fecha;
  final List<TurnoEntity> turnos;
  final PeriodoIndisponibilidad? ausencia;

  /// Nombre del festivo, si lo es
  final String? festivo;
  final Duration planificado;
  final Duration fichado;
  final EstadoJornada estado;
  final List<IncidenciaJornada> incidencias;

  TipoDiaLaboral get tipo {
    final PeriodoIndisponibilidad? a = ausencia;
    if (a != null) {
      return a.esVacaciones ? TipoDiaLaboral.vacaciones : TipoDiaLaboral.ausencia;
    }
    return turnos.isEmpty ? TipoDiaLaboral.libre : TipoDiaLaboral.turno;
  }

  bool get esFestivo => festivo != null;

  bool get conTurno => tipo == TipoDiaLaboral.turno;

  /// Sábados, domingos y festivos no hay mañana/tarde/noche: el turno es una guardia
  bool get esDiaDeGuardia => esFestivo || fecha.weekday == DateTime.saturday || fecha.weekday == DateTime.sunday;

  bool get esGuardia => conTurno && esDiaDeGuardia;

  bool get conFichajes => fichado > Duration.zero;

  /// Incidencias sin resolver (no fichó, sin salida…)
  List<IncidenciaJornada> get pendientes => incidencias.where((IncidenciaJornada i) => !i.resuelta).toList();

  Duration get diferencia => fichado - planificado;

  @override
  List<Object?> get props => <Object?>[fecha, turnos, ausencia, festivo, planificado, fichado, estado, incidencias];
}

/// Totales de un conjunto de días (un mes o el año)
class ResumenCalendario extends Equatable {
  const ResumenCalendario({
    required this.diasTurno,
    required this.diasLibres,
    required this.guardias,
    required this.diasVacaciones,
    required this.ausenciasPorMotivo,
    required this.planificado,
    required this.fichado,
    required this.diasConIncidencias,
    required this.diferencia,
  });

  /// [hoy] separa lo ya vencido: la diferencia solo compara días anteriores a hoy
  factory ResumenCalendario.de(Iterable<DiaLaboral> dias, {DateTime? hoy}) {
    final DateTime ahora = hoy ?? DateTime.now();
    final DateTime corte = DateTime(ahora.year, ahora.month, ahora.day);
    int turno = 0;
    int libres = 0;
    int guardias = 0;
    int vacaciones = 0;
    int incidencias = 0;
    final Map<String, int> ausencias = <String, int>{};
    Duration planificado = Duration.zero;
    Duration fichado = Duration.zero;
    Duration diferencia = Duration.zero;
    for (final DiaLaboral d in dias) {
      switch (d.tipo) {
        case TipoDiaLaboral.turno:
          if (d.esGuardia) {
            guardias++;
          } else {
            turno++;
          }
        case TipoDiaLaboral.libre:
          libres++;
        case TipoDiaLaboral.vacaciones:
          vacaciones++;
        case TipoDiaLaboral.ausencia:
          final String motivo = d.ausencia!.motivo;
          ausencias[motivo] = (ausencias[motivo] ?? 0) + 1;
      }
      planificado += d.planificado;
      fichado += d.fichado;
      diferencia += d.fecha.isBefore(corte) ? d.diferencia : Duration.zero;
      incidencias += d.pendientes.isEmpty ? 0 : 1;
    }
    return ResumenCalendario(
      diasTurno: turno,
      diasLibres: libres,
      guardias: guardias,
      diasVacaciones: vacaciones,
      ausenciasPorMotivo: ausencias,
      planificado: planificado,
      fichado: fichado,
      diasConIncidencias: incidencias,
      diferencia: diferencia,
    );
  }

  /// Días de turno de lunes a viernes laborables
  final int diasTurno;

  /// Turnos en sábado, domingo o festivo
  final int diasLibres;
  final int guardias;
  final int diasVacaciones;

  /// Días de ausencia por motivo ("Baja Médica" → 12)
  final Map<String, int> ausenciasPorMotivo;
  final Duration planificado;
  final Duration fichado;
  final int diasConIncidencias;

  /// Fichado − planificado de los días ya pasados (los futuros aún no se pueden fichar)
  final Duration diferencia;

  int get diasAusencia => ausenciasPorMotivo.values.fold(0, (int a, int b) => a + b);

  @override
  List<Object?> get props => <Object?>[
    diasTurno,
    diasLibres,
    guardias,
    diasVacaciones,
    ausenciasPorMotivo,
    planificado,
    fichado,
    diasConIncidencias,
    diferencia,
  ];
}

/// Construye el calendario laboral de una persona para un año completo
abstract final class CalendarioLaboralCalculator {
  static Map<DateTime, DiaLaboral> construir({
    required PersonalEntity persona,
    required int anio,
    required List<TurnoEntity> turnos,
    required List<RegistroHorarioEntity> fichajes,
    required List<PeriodoIndisponibilidad> periodos,
    required List<ExcepcionFestivoEntity> festivos,
    DateTime? ahora,
  }) {
    final DateTime desde = DateTime(anio);
    final DateTime hasta = DateTime(anio, 12, 31);
    final ControlHorarioPeriodo periodo = JornadaCalculator.calcular(
      JornadaInput(
        desde: desde,
        hasta: hasta,
        personal: <PersonalEntity>[persona],
        turnos: turnos.where((TurnoEntity t) => t.idPersonal == persona.id).toList(),
        fichajes: fichajes.where((RegistroHorarioEntity f) => f.personalId == persona.id).toList(),
        periodos: periodos.where((PeriodoIndisponibilidad p) => p.idPersonal == persona.id).toList(),
        ahora: ahora,
      ),
    );
    final Map<DateTime, JornadaDia> jornadas = <DateTime, JornadaDia>{
      for (final JornadaDia j in periodo.jornadas) j.fecha: j,
    };
    final Map<DateTime, DiaLaboral> dias = <DateTime, DiaLaboral>{};
    for (DateTime d = desde; !d.isAfter(hasta); d = DateTime(d.year, d.month, d.day + 1)) {
      final JornadaDia? j = jornadas[d];
      dias[d] = DiaLaboral(
        fecha: d,
        turnos: j?.turnos ?? const <TurnoEntity>[],
        ausencia: j?.ausencia,
        festivo: nombreFestivo(festivos, d),
        planificado: j?.planificado ?? Duration.zero,
        fichado: j?.trabajado ?? Duration.zero,
        estado: j?.estado ?? EstadoJornada.libre,
        incidencias: j?.incidencias ?? const <IncidenciaJornada>[],
      );
    }
    return dias;
  }

  /// Nombre del festivo activo de [dia] (los anuales coinciden por día y mes)
  static String? nombreFestivo(List<ExcepcionFestivoEntity> festivos, DateTime dia) {
    for (final ExcepcionFestivoEntity f in festivos) {
      if (!f.activo || f.tipo.toUpperCase() != 'FESTIVO') {
        continue;
      }
      final DateTime fecha = TurnoAusenciasChecker.soloFecha(f.fecha);
      final bool mismoDia = fecha.month == dia.month && fecha.day == dia.day;
      if (mismoDia && (fecha.year == dia.year || f.repetirAnualmente)) {
        return f.nombre;
      }
    }
    return null;
  }

  /// Días de un mes concreto, en orden
  static List<DiaLaboral> delMes(Map<DateTime, DiaLaboral> dias, int anio, int mes) {
    final int total = DateTime(anio, mes + 1, 0).day;
    return <DiaLaboral>[
      for (int d = 1; d <= total; d++) dias[DateTime(anio, mes, d)] ?? DiaLaboral(fecha: DateTime(anio, mes, d)),
    ];
  }
}
