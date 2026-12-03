import 'package:ambutrack_web/features/taller/presentation/bloc/historial_entrada.dart';
import 'package:equatable/equatable.dart';

/// Estados del HistorialReparacionesBloc
abstract class HistorialReparacionesState extends Equatable {
  const HistorialReparacionesState();

  @override
  List<Object?> get props => <Object?>[];
}

class HistorialReparacionesInitial extends HistorialReparacionesState {
  const HistorialReparacionesInitial();
}

class HistorialReparacionesLoading extends HistorialReparacionesState {
  const HistorialReparacionesLoading();
}

/// Historial unificado: reparaciones, mantenimientos e ITV
class HistorialReparacionesLoaded extends HistorialReparacionesState {
  const HistorialReparacionesLoaded({required this.entradas, this.fuentesConError = const <String>[]});

  final List<HistorialEntrada> entradas;

  /// Fuentes que no se pudieron cargar (el historial puede estar incompleto)
  final List<String> fuentesConError;

  @override
  List<Object?> get props => <Object?>[entradas, fuentesConError];
}

class HistorialReparacionesError extends HistorialReparacionesState {
  const HistorialReparacionesError({required this.message});

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}
