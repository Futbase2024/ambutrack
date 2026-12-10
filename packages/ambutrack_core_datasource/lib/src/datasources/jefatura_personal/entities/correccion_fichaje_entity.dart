import 'package:equatable/equatable.dart';

/// Corrección de una jornada hecha por jefatura (constancia de auditoría)
class CorreccionFichajeEntity extends Equatable {
  const CorreccionFichajeEntity({
    required this.id,
    required this.entradaNueva,
    required this.salidaNueva,
    required this.motivo,
    required this.creadaAt,
    this.personalNombre,
    this.entradaAnterior,
    this.salidaAnterior,
    this.corregidoPorNombre,
  });

  final String id;
  final String? personalNombre;
  final DateTime? entradaAnterior;
  final DateTime? salidaAnterior;
  final DateTime entradaNueva;
  final DateTime salidaNueva;
  final String motivo;
  final String? corregidoPorNombre;
  final DateTime creadaAt;

  @override
  List<Object?> get props => <Object?>[id];
}
