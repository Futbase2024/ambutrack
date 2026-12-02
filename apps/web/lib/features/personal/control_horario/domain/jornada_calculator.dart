import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';

/// Datos de entrada del cálculo de jornadas
class JornadaInput {
  const JornadaInput({
    required this.desde,
    required this.hasta,
    required this.personal,
    required this.turnos,
    required this.fichajes,
    this.periodos = const <PeriodoIndisponibilidad>[],
    this.acciones = const <ControlHorarioAccionEntity>[],
    this.ahora,
  });

  /// Rango inclusivo por días
  final DateTime desde;
  final DateTime hasta;
  final List<PersonalEntity> personal;
  final List<TurnoEntity> turnos;
  final List<RegistroHorarioEntity> fichajes;
  final List<PeriodoIndisponibilidad> periodos;
  final List<ControlHorarioAccionEntity> acciones;

  /// Momento actual (inyectable para tests)
  final DateTime? ahora;
}

/// Cálculo puro de jornadas: empareja fichajes, los cruza con turnos y
/// ausencias, detecta incidencias y totaliza por persona.
///
/// - Sin pausas: cada entrada abre un tramo y la siguiente salida lo cierra.
/// - La jornada cuenta en el día en que empieza (noches incluidas).
/// - Un tramo de más de [maxTramo] se considera un olvido de salida.
abstract final class JornadaCalculator {
  static const Duration maxTramo = Duration(hours: 16);
  static const Duration margen = Duration(minutes: 30);

  static DateTime soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _clave(String personalId, DateTime d) => '$personalId|${d.year}-${d.month}-${d.day}';

  static ControlHorarioPeriodo calcular(JornadaInput input) {
    final DateTime ahora = input.ahora ?? DateTime.now();
    final DateTime desde = soloFecha(input.desde);
    final DateTime hasta = soloFecha(input.hasta);

    final Map<String, List<TramoFichaje>> tramos = _tramosPorDia(input.fichajes);
    final Map<String, List<TurnoEntity>> turnos = <String, List<TurnoEntity>>{};
    for (final TurnoEntity t in input.turnos.where((TurnoEntity t) => t.activo)) {
      turnos.putIfAbsent(_clave(t.idPersonal, soloFecha(t.fechaInicio.toLocal())), () => <TurnoEntity>[]).add(t);
    }
    final Map<String, List<ControlHorarioAccionEntity>> acciones = <String, List<ControlHorarioAccionEntity>>{};
    for (final ControlHorarioAccionEntity a in input.acciones) {
      acciones.putIfAbsent(_clave(a.personalId, soloFecha(a.fecha)), () => <ControlHorarioAccionEntity>[]).add(a);
    }

    final List<JornadaDia> jornadas = <JornadaDia>[];
    final List<PersonalEntity> personas = List<PersonalEntity>.of(input.personal)
      ..sort((PersonalEntity a, PersonalEntity b) => a.nombreCompleto.compareTo(b.nombreCompleto));
    for (DateTime d = desde; !d.isAfter(hasta); d = DateTime(d.year, d.month, d.day + 1)) {
      for (final PersonalEntity p in personas) {
        final String k = _clave(p.id, d);
        final PeriodoIndisponibilidad? ausencia = _ausencia(input.periodos, p.id, d);
        final List<TurnoEntity> ts = turnos[k] ?? const <TurnoEntity>[];
        final List<TramoFichaje> tr = tramos[k] ?? const <TramoFichaje>[];
        if (ts.isEmpty && tr.isEmpty && ausencia == null) {
          continue;
        }
        jornadas.add(_jornada(p, d, ts, tr, ausencia, acciones[k] ?? const <ControlHorarioAccionEntity>[], ahora));
      }
    }
    return ControlHorarioPeriodo(desde: desde, hasta: hasta, jornadas: jornadas, resumenes: _resumenes(jornadas));
  }

  /// Empareja entradas y salidas por persona y las agrupa por día de inicio
  static Map<String, List<TramoFichaje>> _tramosPorDia(List<RegistroHorarioEntity> fichajes) {
    final Map<String, List<RegistroHorarioEntity>> porPersona = <String, List<RegistroHorarioEntity>>{};
    for (final RegistroHorarioEntity f in fichajes.where((RegistroHorarioEntity f) => f.activo)) {
      porPersona.putIfAbsent(f.personalId, () => <RegistroHorarioEntity>[]).add(f);
    }
    final Map<String, List<TramoFichaje>> resultado = <String, List<TramoFichaje>>{};
    void add(String personalId, TramoFichaje t) {
      final DateTime dia = soloFecha((t.inicio ?? t.fin)!);
      resultado.putIfAbsent(_clave(personalId, dia), () => <TramoFichaje>[]).add(t);
    }

    porPersona.forEach((String personalId, List<RegistroHorarioEntity> lista) {
      lista.sort((RegistroHorarioEntity a, RegistroHorarioEntity b) => a.fechaHora.compareTo(b.fechaHora));
      RegistroHorarioEntity? abierta;
      for (final RegistroHorarioEntity f in lista) {
        final bool esEntrada = f.tipo.toLowerCase() == 'entrada';
        if (esEntrada) {
          if (abierta != null) {
            add(personalId, TramoFichaje(entrada: abierta));
          }
          abierta = f;
        } else if (abierta != null && f.fechaHora.difference(abierta.fechaHora) <= maxTramo) {
          add(personalId, TramoFichaje(entrada: abierta, salida: f));
          abierta = null;
        } else {
          if (abierta != null) {
            add(personalId, TramoFichaje(entrada: abierta));
            abierta = null;
          }
          add(personalId, TramoFichaje(salida: f));
        }
      }
      if (abierta != null) {
        add(personalId, TramoFichaje(entrada: abierta));
      }
    });
    return resultado;
  }

  static PeriodoIndisponibilidad? _ausencia(List<PeriodoIndisponibilidad> periodos, String personalId, DateTime d) {
    for (final PeriodoIndisponibilidad p in periodos) {
      if (p.idPersonal == personalId && p.contieneDia(d)) {
        return p;
      }
    }
    return null;
  }

  static Duration duracionTurno(TurnoEntity t) => t.finReal.difference(t.inicioReal);

  static JornadaDia _jornada(
    PersonalEntity p,
    DateTime fecha,
    List<TurnoEntity> turnos,
    List<TramoFichaje> tramos,
    PeriodoIndisponibilidad? ausencia,
    List<ControlHorarioAccionEntity> acciones,
    DateTime ahora,
  ) {
    final List<TramoFichaje> ordenados = List<TramoFichaje>.of(tramos)
      ..sort((TramoFichaje a, TramoFichaje b) => (a.inicio ?? a.fin)!.compareTo((b.inicio ?? b.fin)!));
    DateTime? enCursoDesde;
    Duration trabajado = Duration.zero;
    final List<_Inc> inc = <_Inc>[];
    for (final TramoFichaje t in ordenados) {
      if (t.completo) {
        trabajado += t.duracion;
      } else if (t.entrada != null) {
        final bool abiertoAhora = ahora.difference(t.inicio!) < maxTramo && !t.inicio!.isAfter(ahora);
        if (abiertoAhora && t == ordenados.last) {
          enCursoDesde = t.inicio;
          trabajado += ahora.difference(t.inicio!);
        } else {
          inc.add(_Inc(TipoIncidenciaJornada.sinSalida, 'entrada ${_hhmm(t.inicio!)}'));
        }
      } else {
        inc.add(_Inc(TipoIncidenciaJornada.salidaSinEntrada, 'salida ${_hhmm(t.fin!)}'));
      }
    }

    final Duration planificado = ausencia != null && ordenados.isEmpty
        ? Duration.zero
        : turnos.fold(Duration.zero, (Duration a, TurnoEntity t) => a + duracionTurno(t));
    final DateTime? inicioPlan = turnos.isEmpty ? null : turnos.map((TurnoEntity t) => t.inicioReal).reduce(_min);
    final DateTime? finPlan = turnos.isEmpty ? null : turnos.map((TurnoEntity t) => t.finReal).reduce(_max);
    final DateTime? entrada = ordenados.map((TramoFichaje t) => t.inicio).whereType<DateTime>().firstOrNull;
    final DateTime? salida = ordenados.map((TramoFichaje t) => t.fin).whereType<DateTime>().lastOrNull;

    if (turnos.isNotEmpty && ordenados.isEmpty && ausencia == null && inicioPlan!.isBefore(ahora)) {
      inc.add(_Inc(TipoIncidenciaJornada.noFicho, 'turno ${_hhmm(inicioPlan)}-${_hhmm(finPlan!)}'));
    }
    if (turnos.isEmpty && ordenados.isNotEmpty) {
      inc.add(const _Inc(TipoIncidenciaJornada.sinTurno, null));
    }
    if (inicioPlan != null && entrada != null && entrada.difference(inicioPlan) > margen) {
      inc.add(_Inc(TipoIncidenciaJornada.retraso, '+${entrada.difference(inicioPlan).inMinutes} min'));
    }
    final bool cerrada = enCursoDesde == null && ordenados.isNotEmpty && ordenados.last.completo;
    if (finPlan != null && salida != null && cerrada && finPlan.difference(salida) > margen) {
      inc.add(_Inc(TipoIncidenciaJornada.salidaAnticipada, '-${finPlan.difference(salida).inMinutes} min'));
    }
    final bool manual = ordenados.any(
      (TramoFichaje t) => (t.entrada?.esManual ?? false) || (t.salida?.esManual ?? false),
    );
    if (manual) {
      inc.add(const _Inc(TipoIncidenciaJornada.manual, null));
    }

    final List<IncidenciaJornada> incidencias = <IncidenciaJornada>[
      for (final _Inc i in inc)
        IncidenciaJornada(tipo: i.tipo, detalle: i.detalle, resolucion: _resolucion(acciones, i.tipo)),
    ];
    return JornadaDia(
      personal: p,
      fecha: fecha,
      turnos: turnos,
      tramos: ordenados,
      incidencias: incidencias,
      estado: _estado(ordenados, turnos, ausencia, enCursoDesde, incidencias, inicioPlan, ahora),
      trabajado: trabajado,
      planificado: planificado,
      enCursoDesde: enCursoDesde,
      ausencia: ausencia,
      acciones: acciones,
    );
  }

  static ControlHorarioAccionEntity? _resolucion(
    List<ControlHorarioAccionEntity> acciones,
    TipoIncidenciaJornada tipo,
  ) {
    for (final ControlHorarioAccionEntity a in acciones.reversed) {
      final bool resuelve = a.accion == AccionControlHorario.justificada || a.accion == AccionControlHorario.descartada;
      if (resuelve && a.tipoIncidencia == tipo.valor) {
        return a;
      }
    }
    return null;
  }

  static EstadoJornada _estado(
    List<TramoFichaje> tramos,
    List<TurnoEntity> turnos,
    PeriodoIndisponibilidad? ausencia,
    DateTime? enCursoDesde,
    List<IncidenciaJornada> incidencias,
    DateTime? inicioPlan,
    DateTime ahora,
  ) {
    if (enCursoDesde != null) {
      return EstadoJornada.enCurso;
    }
    if (tramos.isEmpty) {
      if (ausencia != null) {
        return EstadoJornada.ausencia;
      }
      if (turnos.isEmpty) {
        return EstadoJornada.libre;
      }
      return inicioPlan!.isAfter(ahora) ? EstadoJornada.pendiente : EstadoJornada.sinFichaje;
    }
    final bool rota = incidencias.any(
      (IncidenciaJornada i) =>
          i.tipo == TipoIncidenciaJornada.sinSalida || i.tipo == TipoIncidenciaJornada.salidaSinEntrada,
    );
    return rota ? EstadoJornada.incompleta : EstadoJornada.completa;
  }

  static List<ResumenPersona> _resumenes(List<JornadaDia> jornadas) {
    final Map<String, List<JornadaDia>> porPersona = <String, List<JornadaDia>>{};
    for (final JornadaDia j in jornadas) {
      porPersona.putIfAbsent(j.personal.id, () => <JornadaDia>[]).add(j);
    }
    final List<ResumenPersona> lista = porPersona.values.map(_resumen).toList()
      ..sort((ResumenPersona a, ResumenPersona b) => a.personal.nombreCompleto.compareTo(b.personal.nombreCompleto));
    return lista;
  }

  static ResumenPersona _resumen(List<JornadaDia> js) {
    Duration extra = Duration.zero;
    Duration deficit = Duration.zero;
    int retrasos = 0;
    int minutosRetraso = 0;
    for (final JornadaDia j in js) {
      if (j.estado == EstadoJornada.completa || j.estado == EstadoJornada.sinFichaje) {
        final Duration d = j.diferencia;
        if (d > Duration.zero) {
          extra += d;
        } else {
          deficit -= d;
        }
      }
      final DateTime? entrada = j.entrada;
      final DateTime? inicioPlan = j.inicioPlan;
      if (entrada != null && inicioPlan != null && entrada.difference(inicioPlan) > margen) {
        retrasos++;
        minutosRetraso += entrada.difference(inicioPlan).inMinutes;
      }
    }
    return ResumenPersona(
      personal: js.first.personal,
      diasTrabajados: js.where((JornadaDia j) => j.trabajado > Duration.zero).length,
      planificado: js.fold(Duration.zero, (Duration a, JornadaDia j) => a + j.planificado),
      trabajado: js.fold(Duration.zero, (Duration a, JornadaDia j) => a + j.trabajado),
      extra: extra,
      deficit: deficit,
      diasAusencia: js.where((JornadaDia j) => j.ausencia != null && !j.ausencia!.esVacaciones).length,
      diasVacaciones: js.where((JornadaDia j) => j.ausencia?.esVacaciones ?? false).length,
      incidenciasPendientes: js.fold(0, (int a, JornadaDia j) => a + j.pendientes.length),
      retrasos: retrasos,
      minutosRetraso: minutosRetraso,
      jornadasConTurno: js.where((JornadaDia j) => j.turnos.isNotEmpty && j.tramos.isNotEmpty).length,
    );
  }

  static DateTime _min(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
  static DateTime _max(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

  static String _hhmm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _Inc {
  const _Inc(this.tipo, this.detalle);

  final TipoIncidenciaJornada tipo;
  final String? detalle;
}
