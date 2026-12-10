import 'package:equatable/equatable.dart';

/// Fases del guardado de una ITS
enum ItsEdicionFase { inactivo, guardando, guardada, error }

/// Estado del formulario de ITS
class ItsEdicionState extends Equatable {
  const ItsEdicionState({this.fase = ItsEdicionFase.inactivo, this.error});

  final ItsEdicionFase fase;
  final String? error;

  @override
  List<Object?> get props => <Object?>[fase, error];
}
