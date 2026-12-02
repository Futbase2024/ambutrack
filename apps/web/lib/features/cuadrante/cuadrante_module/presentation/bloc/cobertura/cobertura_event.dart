import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/bloc/cobertura/cobertura_state.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:equatable/equatable.dart';

/// Eventos del BLoC de cobertura (calendario y disponibilidad)
sealed class CoberturaEvent extends Equatable {
  const CoberturaEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// Calcula la cobertura del rango [desde]-[hasta] (inclusivo)
final class CoberturaCargaSolicitada extends CoberturaEvent {
  const CoberturaCargaSolicitada({
    required this.desde,
    required this.hasta,
    required this.personal,
    this.contratoId,
    this.dotacionId,
  });

  final DateTime desde;
  final DateTime hasta;
  final List<PersonalEntity> personal;
  final String? contratoId;
  final String? dotacionId;

  @override
  List<Object?> get props => <Object?>[desde, hasta, personal, contratoId, dotacionId];
}

/// Selecciona un día (y opcionalmente una dotación) para ver el detalle
final class CoberturaSeleccionCambiada extends CoberturaEvent {
  const CoberturaSeleccionCambiada({this.fecha, this.dotacionId});

  final DateTime? fecha;
  final String? dotacionId;

  @override
  List<Object?> get props => <Object?>[fecha, dotacionId];
}

/// Cambia el modo de lectura del calendario (global / franjas)
final class CoberturaModoCambiado extends CoberturaEvent {
  const CoberturaModoCambiado(this.modo);

  final ModoCobertura modo;

  @override
  List<Object?> get props => <Object?>[modo];
}

/// Limita el calendario a una dotación concreta (null = todas)
final class CoberturaDotacionVistaCambiada extends CoberturaEvent {
  const CoberturaDotacionVistaCambiada(this.dotacionId);

  final String? dotacionId;

  @override
  List<Object?> get props => <Object?>[dotacionId];
}
