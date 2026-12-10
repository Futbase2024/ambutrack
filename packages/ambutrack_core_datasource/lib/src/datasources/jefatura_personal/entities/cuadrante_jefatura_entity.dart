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
    this.categoria,
    this.horaInicio,
    this.horaFin,
    this.matricula,
    this.ausente = false,
  });

  final String nombre;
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
    this.turnos = const <TurnoCuadranteEntity>[],
  });

  final FranjaTurno franja;
  final int requerido;
  final int cubierto;
  final List<TurnoCuadranteEntity> turnos;

  /// Puestos sin cubrir (0 si sobra gente)
  int get huecos => requerido > cubierto ? requerido - cubierto : 0;

  @override
  List<Object?> get props => <Object?>[franja, requerido, cubierto, turnos];
}
