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
/// - Los turnos sin dotación se asocian si solo hay una dotación compatible
///   (misma franja y misma base/contrato); si no, quedan como "sin dotación".
abstract final class CoberturaCalculator {
  static DateTime soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Fecha (local) en la que empieza el turno
  static DateTime fechaTurno(TurnoEntity t) => soloFecha(t.fechaInicio.toLocal());

  static CoberturaPeriodo calcular(CoberturaInput input) {
    final List<DotacionEntity> todas = input.dotaciones.where((DotacionEntity d) => d.activo).toList();
    final Map<String, TipoTurno> franjas = <String, TipoTurno>{
      for (final DotacionEntity d in todas) d.id: franjaDotacion(d, input.plantillas),
    };
    final List<DotacionEntity> evaluadas = todas.where((DotacionEntity d) => _pasaFiltro(d, input)).toList();
    final Set<String> idsEvaluadas = evaluadas.map((DotacionEntity d) => d.id).toSet();
    final List<TurnoEntity> activos = input.turnos.where((TurnoEntity t) => t.activo).toList();

    final List<CoberturaDia> dias = <CoberturaDia>[];
    final DateTime fin = soloFecha(input.hasta);
    for (DateTime dia = soloFecha(input.desde); !dia.isAfter(fin); dia = DateTime(dia.year, dia.month, dia.day + 1)) {
      final DateTime fecha = dia;
      final List<TurnoEntity> delDia = activos.where((TurnoEntity t) => fechaTurno(t) == fecha).toList();
      final List<DotacionEntity> aplican = todas
          .where((DotacionEntity d) => d.esVigenteEn(fecha) && d.aplicaEnDia(fecha.weekday))
          .toList();

      final Map<String, List<TurnoEntity>> porDotacion = <String, List<TurnoEntity>>{};
      final List<TurnoEntity> sinDotacion = <TurnoEntity>[];
      for (final TurnoEntity t in delDia) {
        final String? id = asociarDotacion(t, aplican, franjas);
        if (id == null) {
          sinDotacion.add(t);
        } else {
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
          festivo: _festivo(fecha, input.festivos),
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

  /// Id de la dotación a la que cuenta el turno, o null si no se puede asociar
  static String? asociarDotacion(TurnoEntity t, List<DotacionEntity> aplican, Map<String, TipoTurno> franjas) {
    if (t.idDotacion != null && t.idDotacion!.isNotEmpty) {
      return aplican.any((DotacionEntity d) => d.id == t.idDotacion) ? t.idDotacion : null;
    }
    final TipoTurno franja = franjaTurno(t);
    List<DotacionEntity> candidatas = aplican.where((DotacionEntity d) {
      final TipoTurno f = franjas[d.id]!;
      return f == franja || f == TipoTurno.personalizado;
    }).toList();
    if (t.idBase != null || t.idContrato != null) {
      candidatas = candidatas
          .where((DotacionEntity d) =>
              (t.idBase != null && d.baseId == t.idBase) || (t.idContrato != null && d.contratoId == t.idContrato))
          .toList();
    }
    return candidatas.length == 1 ? candidatas.first.id : null;
  }

  static String? _festivo(DateTime fecha, List<ExcepcionFestivoEntity> festivos) {
    for (final ExcepcionFestivoEntity f in festivos) {
      if (!f.activo) {
        continue;
      }
      final bool mismoDia = f.fecha.month == fecha.month && f.fecha.day == fecha.day;
      if (mismoDia && (f.repetirAnualmente || f.fecha.year == fecha.year)) {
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
