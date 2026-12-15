import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:equatable/equatable.dart';

/// Nivel de cobertura de una celda (día, dotación, franja...)
enum NivelCobertura {
  /// No se requiere personal (la dotación no aplica ese día)
  sinNecesidad('Sin necesidad'),

  /// Se requiere personal pero no hay ningún turno planificado en el día
  sinPlanificar('Sin planificar'),

  /// < 50 %
  critico('Crítico (<50%)'),

  /// 50 - 84 %
  bajo('Bajo (50-84%)'),

  /// 85 - 100 %
  cubierto('Cubierto (85-100%)'),

  /// > 100 %
  exceso('Exceso (>100%)');

  const NivelCobertura(this.etiqueta);

  final String etiqueta;
}

/// Franjas que se muestran como mini-barras (M/T/N)
const List<TipoTurno> kFranjasPrincipales = <TipoTurno>[TipoTurno.manana, TipoTurno.tarde, TipoTurno.noche];

/// Puestos requeridos frente a turnos programados
class CoberturaCelda extends Equatable {
  const CoberturaCelda({this.requerido = 0, this.programado = 0});

  static const CoberturaCelda vacia = CoberturaCelda();

  final int requerido;
  final int programado;

  /// Huecos sin cubrir
  int get faltan => requerido > programado ? requerido - programado : 0;

  /// Porcentaje entero (sin decimales)
  int get porcentaje => requerido == 0 ? 0 : (programado * 100 / requerido).round();

  /// Nivel de la celda. [diaPlanificado] indica si hay algún turno ese día.
  NivelCobertura nivel({bool diaPlanificado = true}) {
    if (requerido == 0) {
      return NivelCobertura.sinNecesidad;
    }
    if (programado == 0 && !diaPlanificado) {
      return NivelCobertura.sinPlanificar;
    }
    final int p = porcentaje;
    if (p < 50) {
      return NivelCobertura.critico;
    }
    if (p < 85) {
      return NivelCobertura.bajo;
    }
    if (p <= 100) {
      return NivelCobertura.cubierto;
    }
    return NivelCobertura.exceso;
  }

  CoberturaCelda operator +(CoberturaCelda o) =>
      CoberturaCelda(requerido: requerido + o.requerido, programado: programado + o.programado);

  @override
  List<Object?> get props => <Object?>[requerido, programado];
}

/// Cobertura de una dotación en un día concreto
class CoberturaDotacionDia extends Equatable {
  const CoberturaDotacionDia({
    required this.dotacion,
    required this.franja,
    required this.celda,
    required this.turnos,
  });

  final DotacionEntity dotacion;

  /// Franja que cubre la dotación (de su plantilla o deducida del nombre)
  final TipoTurno franja;
  final CoberturaCelda celda;

  /// Turnos que cuentan para esta dotación (asignados o inferidos)
  final List<TurnoEntity> turnos;

  @override
  List<Object?> get props => <Object?>[dotacion.id, franja, celda, turnos];
}

/// Cobertura completa de un día
class CoberturaDia extends Equatable {
  const CoberturaDia({
    required this.fecha,
    required this.dotaciones,
    required this.turnosSinDotacion,
    required this.ausencias,
    this.festivo,
  });

  final DateTime fecha;
  final List<CoberturaDotacionDia> dotaciones;

  /// Turnos del día que no se han podido asociar a ninguna dotación
  final List<TurnoEntity> turnosSinDotacion;

  /// Personas con ausencia o vacaciones aprobadas ese día
  final List<PeriodoIndisponibilidad> ausencias;

  /// Nombre del festivo/excepción, si lo hay
  final String? festivo;

  CoberturaCelda get total =>
      dotaciones.fold(CoberturaCelda.vacia, (CoberturaCelda a, CoberturaDotacionDia d) => a + d.celda);

  /// Hay algún turno planificado ese día (con o sin dotación)
  bool get planificado =>
      turnosSinDotacion.isNotEmpty || dotaciones.any((CoberturaDotacionDia d) => d.turnos.isNotEmpty);

  NivelCobertura get nivel => total.nivel(diaPlanificado: planificado);

  /// Cobertura agregada por franja
  CoberturaCelda franja(TipoTurno franja) => dotaciones
      .where((CoberturaDotacionDia d) => d.franja == franja)
      .fold(CoberturaCelda.vacia, (CoberturaCelda a, CoberturaDotacionDia d) => a + d.celda);

  /// Cobertura de una dotación concreta (vacía si no aplica)
  CoberturaCelda dotacion(String idDotacion) {
    for (final CoberturaDotacionDia d in dotaciones) {
      if (d.dotacion.id == idDotacion) {
        return d.celda;
      }
    }
    return CoberturaCelda.vacia;
  }

  @override
  List<Object?> get props => <Object?>[fecha, dotaciones, turnosSinDotacion, ausencias, festivo];
}

/// Horas planificadas de una persona en el periodo
class CargaPersonal extends Equatable {
  const CargaPersonal({required this.personal, required this.horas, required this.turnos});

  final PersonalEntity personal;
  final double horas;
  final int turnos;

  @override
  List<Object?> get props => <Object?>[personal.id, horas, turnos];
}

/// Persona libre que puede cubrir un hueco
class CandidatoHueco extends Equatable {
  const CandidatoHueco({required this.personal, required this.horasPeriodo, required this.afin});

  final PersonalEntity personal;
  final double horasPeriodo;

  /// Pertenece a la misma dotación/base que el hueco
  final bool afin;

  @override
  List<Object?> get props => <Object?>[personal.id, horasPeriodo, afin];
}

/// Resultado del cálculo de cobertura para un rango de fechas
class CoberturaPeriodo extends Equatable {
  const CoberturaPeriodo({
    required this.desde,
    required this.hasta,
    required this.dias,
    required this.dotaciones,
    required this.franjas,
    required this.cargas,
    required this.periodos,
    required this.personal,
    this.ocupados = const <String>{},
  });

  /// Clave `idPersonal|fecha` de cada persona con turno ese día
  static String claveOcupado(String idPersonal, DateTime fecha) =>
      '$idPersonal|${fecha.year}-${fecha.month}-${fecha.day}';

  final DateTime desde;
  final DateTime hasta;
  final List<CoberturaDia> dias;

  /// Dotaciones evaluadas y su franja
  final List<DotacionEntity> dotaciones;
  final Map<String, TipoTurno> franjas;

  /// Carga por persona (ordenada de más a menos horas)
  final List<CargaPersonal> cargas;

  /// Ausencias/vacaciones del rango
  final List<PeriodoIndisponibilidad> periodos;

  /// Personal disponible para sugerir candidatos
  final List<PersonalEntity> personal;
  final Set<String> ocupados;

  bool estaOcupado(String idPersonal, DateTime fecha) => ocupados.contains(claveOcupado(idPersonal, fecha));

  CoberturaCelda get total => dias.fold(CoberturaCelda.vacia, (CoberturaCelda a, CoberturaDia d) => a + d.total);

  int get huecos => dias.fold(0, (int a, CoberturaDia d) => a + d.total.faltan);

  int get huecosNoche => dias.fold(0, (int a, CoberturaDia d) => a + d.franja(TipoTurno.noche).faltan);

  int get diasCriticos => dias.where((CoberturaDia d) => d.nivel == NivelCobertura.critico).length;

  int get diasSinPlanificar => dias.where((CoberturaDia d) => d.nivel == NivelCobertura.sinPlanificar).length;

  int get turnosSinDotacion => dias.fold(0, (int a, CoberturaDia d) => a + d.turnosSinDotacion.length);

  double get horasPlanificadas => cargas.fold(0, (double a, CargaPersonal c) => a + c.horas);

  CoberturaDia? dia(DateTime fecha) {
    for (final CoberturaDia d in dias) {
      if (d.fecha.year == fecha.year && d.fecha.month == fecha.month && d.fecha.day == fecha.day) {
        return d;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[desde, hasta, dias, dotaciones, franjas, cargas, periodos, personal, ocupados];
}

/// Horario en minutos desde las 00:00 del día de inicio (el fin pasa de 1440 si acaba al día siguiente)
class IntervaloHorario {
  const IntervaloHorario(this.inicio, this.fin);

  final int inicio;
  final int fin;

  static IntervaloHorario? de(String inicio, String fin) {
    final int? i = _minutos(inicio);
    final int? f = _minutos(fin);
    if (i == null || f == null) {
      return null;
    }
    return IntervaloHorario(i, f <= i ? f + 1440 : f);
  }

  static int? _minutos(String hora) {
    final List<String> partes = hora.split(':');
    final int? h = int.tryParse(partes.first);
    final int? m = partes.length > 1 ? int.tryParse(partes[1]) : 0;
    return h == null || m == null ? null : h * 60 + m;
  }

  bool contiene(IntervaloHorario otro) => inicio <= otro.inicio && fin >= otro.fin;
}
