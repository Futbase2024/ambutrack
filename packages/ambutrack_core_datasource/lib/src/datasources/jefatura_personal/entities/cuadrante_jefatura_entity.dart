import 'package:equatable/equatable.dart';

/// Franja horaria del cuadrante
enum FranjaTurno {
  manana('manana', 'Mañana'),
  tarde('tarde', 'Tarde'),
  noche('noche', 'Noche');

  const FranjaTurno(this.valor, this.etiqueta);

  final String valor;
  final String etiqueta;

  static FranjaTurno desde(String? valor) =>
      FranjaTurno.values.firstWhere((FranjaTurno f) => f.valor == valor, orElse: () => FranjaTurno.manana);
}

/// Turno asignado a un trabajador en un día
class TurnoCuadranteEntity extends Equatable {
  const TurnoCuadranteEntity({
    required this.nombre,
    this.personalId,
    this.base,
    this.categoria,
    this.horaInicio,
    this.horaFin,
    this.matricula,
    this.ausente = false,
  });

  final String nombre;
  final String? personalId;
  final String? base;
  final String? categoria;
  final String? horaInicio;
  final String? horaFin;
  final String? matricula;

  /// Tiene vacaciones o ausencia aprobada ese día (no cuenta para la cobertura)
  final bool ausente;

  @override
  List<Object?> get props => <Object?>[nombre, horaInicio, horaFin, matricula, ausente];
}

/// Cobertura de una franja: puestos de las dotaciones frente a turnos asignados
class CoberturaFranjaEntity extends Equatable {
  const CoberturaFranjaEntity({
    required this.franja,
    required this.requerido,
    required this.cubierto,
    this.horaInicio,
    this.horaFin,
    this.turnos = const <TurnoCuadranteEntity>[],
    this.huecosDetalle = const <HuecoDotacionEntity>[],
  });

  final FranjaTurno franja;
  final int requerido;
  final int cubierto;

  /// Horario de la franja según las plantillas de sus dotaciones ("07:00")
  final String? horaInicio;
  final String? horaFin;
  final List<TurnoCuadranteEntity> turnos;

  /// Dotaciones de la franja con puestos sin cubrir
  final List<HuecoDotacionEntity> huecosDetalle;

  /// "07:00–15:00" o null si no hay plantilla
  String? get horario => horaInicio != null && horaFin != null ? '$horaInicio–$horaFin' : null;

  /// Puestos sin cubrir (0 si sobra gente)
  int get huecos => requerido > cubierto ? requerido - cubierto : 0;

  @override
  List<Object?> get props => <Object?>[franja, requerido, cubierto, horaInicio, horaFin, turnos, huecosDetalle];
}

/// Dotación con puestos sin cubrir en una franja
class HuecoDotacionEntity extends Equatable {
  const HuecoDotacionEntity({required this.faltan, this.dotacionId, this.dotacion, this.base});

  final String? dotacionId;
  final String? dotacion;
  final String? base;
  final int faltan;

  @override
  List<Object?> get props => <Object?>[dotacionId, faltan];
}

/// Cobertura de un día (vista semanal): franjas sin detalle de turnos
class CoberturaDiaEntity extends Equatable {
  const CoberturaDiaEntity({required this.fecha, required this.franjas});

  final DateTime fecha;
  final List<CoberturaFranjaEntity> franjas;

  int get huecos => franjas.fold<int>(0, (int t, CoberturaFranjaEntity f) => t + f.huecos);

  @override
  List<Object?> get props => <Object?>[fecha, franjas];
}

/// Trabajador que puede cubrir un hueco, con su idoneidad (0-100)
class CandidatoHuecoEntity extends Equatable {
  const CandidatoHuecoEntity({
    required this.personalId,
    required this.nombre,
    required this.idoneidad,
    this.categoria,
    this.base,
    this.descansoOk = true,
    this.mismaBase = false,
    this.turnosSemana = 0,
  });

  final String personalId;
  final String nombre;
  final String? categoria;
  final String? base;
  final int idoneidad;

  /// Respeta 12 h de descanso con sus otros turnos
  final bool descansoOk;
  final bool mismaBase;
  final int turnosSemana;

  @override
  List<Object?> get props => <Object?>[personalId, idoneidad];
}
