import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';

/// Datos de entrada para calcular la cobertura de un rango
class CoberturaInput {
  const CoberturaInput({
    required this.desde,
    required this.hasta,
    required this.turnos,
    required this.dotaciones,
    this.plantillas = const <PlantillaTurnoEntity>[],
    this.festivos = const <ExcepcionFestivoEntity>[],
    this.periodos = const <PeriodoIndisponibilidad>[],
    this.personal = const <PersonalEntity>[],
    this.contratoId,
    this.dotacionId,
  });

  /// Rango inclusivo (por días)
  final DateTime desde;
  final DateTime hasta;
  final List<TurnoEntity> turnos;
  final List<DotacionEntity> dotaciones;
  final List<PlantillaTurnoEntity> plantillas;
  final List<ExcepcionFestivoEntity> festivos;
  final List<PeriodoIndisponibilidad> periodos;
  final List<PersonalEntity> personal;

  /// Filtros del cuadrante
  final String? contratoId;
  final String? dotacionId;

  bool get filtrado => contratoId != null || dotacionId != null;
}

/// Cálculo puro de cobertura: puestos requeridos (dotaciones) frente a turnos.
///
/// - La franja de cada dotación sale de su plantilla de turno (o de su nombre).
/// - En festivo solo piden personal las dotaciones con `aplicaFestivos`.
/// - Los turnos sin dotación se asocian si solo hay una dotación compatible
///   (misma franja y misma base/contrato); si no, quedan como "sin dotación".
/// - Un turno largo cuenta además en las otras franjas cuyo horario cubre entero
///   (7–22 cubre mañana y tarde; 13–7 cubre tarde y noche).
abstract final class CoberturaCalculator {
  static DateTime soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Fecha (local) en la que empieza el turno
  static DateTime fechaTurno(TurnoEntity t) => soloFecha(t.fechaInicio.toLocal());

  static CoberturaPeriodo calcular(CoberturaInput input) {
    final List<DotacionEntity> todas = input.dotaciones.where((DotacionEntity d) => d.activo).toList();
    final Map<String, TipoTurno> franjas = <String, TipoTurno>{
      for (final DotacionEntity d in todas) d.id: franjaDotacion(d, input.plantillas),
    };
    final Map<String, IntervaloHorario> horarios = <String, IntervaloHorario>{
      for (final DotacionEntity d in todas)
        if (_horarioDotacion(d, input.plantillas) case final IntervaloHorario h) d.id: h,
    };
    final List<DotacionEntity> evaluadas = todas.where((DotacionEntity d) => _pasaFiltro(d, input)).toList();
    final Set<String> idsEvaluadas = evaluadas.map((DotacionEntity d) => d.id).toSet();
    final List<TurnoEntity> activos = input.turnos.where((TurnoEntity t) => t.activo).toList();

    final List<CoberturaDia> dias = <CoberturaDia>[];
    final DateTime fin = soloFecha(input.hasta);
    for (DateTime dia = soloFecha(input.desde); !dia.isAfter(fin); dia = DateTime(dia.year, dia.month, dia.day + 1)) {
      final DateTime fecha = dia;
      final List<TurnoEntity> delDia = activos.where((TurnoEntity t) => fechaTurno(t) == fecha).toList();
      final String? festivo = _festivo(fecha, input.festivos);
      final List<DotacionEntity> aplican = todas
          .where((DotacionEntity d) => d.esVigenteEn(fecha) && d.aplicaEnFecha(fecha, esFestivo: festivo != null))
          .toList();

      final Map<String, List<TurnoEntity>> porDotacion = <String, List<TurnoEntity>>{};
      final List<TurnoEntity> sinDotacion = <TurnoEntity>[];
      for (final TurnoEntity t in delDia) {
        final List<String> ids = dotacionesDelTurno(t, aplican, franjas, horarios);
        if (ids.isEmpty) {
          sinDotacion.add(t);
        }
        for (final String id in ids) {
          porDotacion.putIfAbsent(id, () => <TurnoEntity>[]).add(t);
        }
      }

      dias.add(
        CoberturaDia(
          fecha: fecha,
          dotaciones: <CoberturaDotacionDia>[
            for (final DotacionEntity d in aplican)
              if (idsEvaluadas.contains(d.id))
                CoberturaDotacionDia(
                  dotacion: d,
                  franja: franjas[d.id]!,
                  celda: CoberturaCelda(
                    requerido: d.cantidadUnidades,
                    programado: porDotacion[d.id]?.length ?? 0,
                  ),
                  turnos: porDotacion[d.id] ?? const <TurnoEntity>[],
                ),
          ],
          turnosSinDotacion: input.filtrado ? const <TurnoEntity>[] : sinDotacion,
          ausencias: input.periodos.where((PeriodoIndisponibilidad p) => p.contieneDia(fecha)).toList(),
          festivo: festivo,
        ),
      );
    }

    return CoberturaPeriodo(
      desde: soloFecha(input.desde),
      hasta: fin,
      dias: dias,
      dotaciones: evaluadas,
      franjas: franjas,
      cargas: _cargas(input.personal, activos),
      periodos: input.periodos,
      personal: input.personal.where((PersonalEntity p) => p.activo).toList(),
      ocupados: <String>{
        for (final TurnoEntity t in activos) CoberturaPeriodo.claveOcupado(t.idPersonal, fechaTurno(t)),
      },
    );
  }

  static bool _pasaFiltro(DotacionEntity d, CoberturaInput input) {
    if (input.dotacionId != null && d.id != input.dotacionId) {
      return false;
    }
    return input.contratoId == null || d.contratoId == input.contratoId;
  }

  /// Franja de una dotación: tipo de su plantilla o, si no, deducida del nombre
  static TipoTurno franjaDotacion(DotacionEntity d, List<PlantillaTurnoEntity> plantillas) {
    for (final PlantillaTurnoEntity p in plantillas) {
      if (p.id == d.plantillaTurnoId) {
        return p.tipoTurno == TipoTurno.personalizado ? franjaPorHora(p.horaInicio) : p.tipoTurno;
      }
    }
    final String n = d.nombre.toLowerCase();
    if (n.contains('noche') || n.contains('noct')) {
      return TipoTurno.noche;
    }
    if (n.contains('tarde')) {
      return TipoTurno.tarde;
    }
    if (n.contains('mañana') || n.contains('manana')) {
      return TipoTurno.manana;
    }
    return TipoTurno.personalizado;
  }

  /// Franja según la hora de inicio: 05-13 mañana, 13-21 tarde, resto noche
  static TipoTurno franjaPorHora(String hora) {
    final int h = int.tryParse(hora.split(':').first) ?? 0;
    if (h >= 5 && h < 13) {
      return TipoTurno.manana;
    }
    if (h >= 13 && h < 21) {
      return TipoTurno.tarde;
    }
    return TipoTurno.noche;
  }

  static TipoTurno franjaTurno(TurnoEntity t) =>
      t.tipoTurno == TipoTurno.personalizado ? franjaPorHora(t.horaInicio) : t.tipoTurno;

  /// Id de la dotación principal del turno, o null si no se puede asociar.
  /// Si su dotación asignada no pide personal ese día (p. ej. un festivo),
  /// se busca otra compatible por franja.
  static String? asociarDotacion(TurnoEntity t, List<DotacionEntity> aplican, Map<String, TipoTurno> franjas) {
    if (t.idDotacion != null && t.idDotacion!.isNotEmpty && aplican.any((DotacionEntity d) => d.id == t.idDotacion)) {
      return t.idDotacion;
    }
    final TipoTurno franja = franjaTurno(t);
    final List<DotacionEntity> candidatas = _compatibles(t, aplican).where((DotacionEntity d) {
      final TipoTurno f = franjas[d.id]!;
      return f == franja || f == TipoTurno.personalizado;
    }).toList();
    return candidatas.length == 1 ? candidatas.first.id : null;
  }

  /// Dotaciones en las que cuenta el turno: la principal y, por cada otra franja
  /// cuyo horario cubre entero, la única dotación compatible de esa franja
  static List<String> dotacionesDelTurno(
    TurnoEntity t,
    List<DotacionEntity> aplican,
    Map<String, TipoTurno> franjas,
    Map<String, IntervaloHorario> horarios,
  ) {
    final String? principal = asociarDotacion(t, aplican, franjas);
    final IntervaloHorario? turno = IntervaloHorario.de(t.horaInicio, t.horaFin);
    if (turno == null) {
      return <String>[?principal];
    }
    final TipoTurno? franjaPrincipal = principal == null ? null : franjas[principal];
    final Map<TipoTurno, List<String>> porFranja = <TipoTurno, List<String>>{};
    for (final DotacionEntity d in _compatibles(t, aplican)) {
      final TipoTurno f = franjas[d.id]!;
      final IntervaloHorario? h = horarios[d.id];
      if (d.id != principal && f != franjaPrincipal && h != null && turno.contiene(h)) {
        porFranja.putIfAbsent(f, () => <String>[]).add(d.id);
      }
    }
    return <String>[
      ?principal,
      for (final List<String> ids in porFranja.values)
        if (ids.length == 1) ids.first,
    ];
  }

  /// Dotaciones de la misma base o contrato que el turno (todas si no tiene ninguno)
  static Iterable<DotacionEntity> _compatibles(TurnoEntity t, List<DotacionEntity> aplican) {
    if (t.idBase == null && t.idContrato == null) {
      return aplican;
    }
    return aplican.where((DotacionEntity d) =>
        (t.idBase != null && d.baseId == t.idBase) || (t.idContrato != null && d.contratoId == t.idContrato));
  }

  static IntervaloHorario? _horarioDotacion(DotacionEntity d, List<PlantillaTurnoEntity> plantillas) {
    for (final PlantillaTurnoEntity p in plantillas) {
      if (p.id == d.plantillaTurnoId) {
        return IntervaloHorario.de(p.horaInicio, p.horaFin);
      }
    }
    return null;
  }

  static String? _festivo(DateTime fecha, List<ExcepcionFestivoEntity> festivos) {
    for (final ExcepcionFestivoEntity f in festivos) {
      if (f.activo && f.aplicaEn(fecha)) {
        return f.nombre;
      }
    }
    return null;
  }

  static double horasTurno(TurnoEntity t) => t.finReal.difference(t.inicioReal).inMinutes / 60;

  static List<CargaPersonal> _cargas(List<PersonalEntity> personal, List<TurnoEntity> turnos) {
    final Map<String, List<TurnoEntity>> porPersona = <String, List<TurnoEntity>>{};
    for (final TurnoEntity t in turnos) {
      porPersona.putIfAbsent(t.idPersonal, () => <TurnoEntity>[]).add(t);
    }
    final List<CargaPersonal> cargas = <CargaPersonal>[
      for (final PersonalEntity p in personal)
        if (p.activo)
          CargaPersonal(
            personal: p,
            turnos: porPersona[p.id]?.length ?? 0,
            horas: (porPersona[p.id] ?? const <TurnoEntity>[]).fold(0, (double a, TurnoEntity t) => a + horasTurno(t)),
          ),
    ]..sort((CargaPersonal a, CargaPersonal b) => b.horas.compareTo(a.horas));
    return cargas;
  }

  /// Personas libres (sin turno ni ausencia) para cubrir un hueco en [fecha].
  /// Primero las afines a la dotación/base y, dentro, las de menos horas.
  static List<CandidatoHueco> candidatos(CoberturaPeriodo periodo, DateTime fecha, {DotacionEntity? dotacion}) {
    final Map<String, double> horas = <String, double>{
      for (final CargaPersonal c in periodo.cargas) c.personal.id: c.horas,
    };
    final Set<String> ausentes = periodo.periodos
        .where((PeriodoIndisponibilidad p) => p.contieneDia(fecha))
        .map((PeriodoIndisponibilidad p) => p.idPersonal)
        .toSet();
    final List<CandidatoHueco> lista = <CandidatoHueco>[
      for (final PersonalEntity p in periodo.personal)
        if (!ausentes.contains(p.id) && !periodo.estaOcupado(p.id, fecha))
          CandidatoHueco(
            personal: p,
            horasPeriodo: horas[p.id] ?? 0,
            afin: dotacion != null &&
                (p.dotacionId == dotacion.id || (p.baseId != null && p.baseId == dotacion.baseId)),
          ),
    ]..sort((CandidatoHueco a, CandidatoHueco b) {
        if (a.afin != b.afin) {
          return a.afin ? -1 : 1;
        }
        return a.horasPeriodo.compareTo(b.horasPeriodo);
      });
    return lista;
  }
}
