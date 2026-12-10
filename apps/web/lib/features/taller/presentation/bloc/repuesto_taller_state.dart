import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Estados del RepuestoTallerBloc
abstract class RepuestoTallerState extends Equatable {
  const RepuestoTallerState();

  @override
  List<Object?> get props => <Object?>[];
}

class RepuestoTallerInitial extends RepuestoTallerState {
  const RepuestoTallerInitial();
}

class RepuestoTallerLoading extends RepuestoTallerState {
  const RepuestoTallerLoading();
}

class RepuestoTallerLoaded extends RepuestoTallerState {
  const RepuestoTallerLoaded({required this.repuestos});

  final List<RepuestoTallerEntity> repuestos;

  @override
  List<Object?> get props => <Object?>[repuestos];
}

class RepuestoTallerError extends RepuestoTallerState {
  const RepuestoTallerError({required this.message});

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}
