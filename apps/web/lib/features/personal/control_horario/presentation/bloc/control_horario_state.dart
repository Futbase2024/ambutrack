import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:equatable/equatable.dart';

enum ControlHorarioStatus { inicial, cargando, listo, error }

/// Resultado de la última corrección (lo escuchan los diálogos)
enum OperacionStatus { ninguna, guardando, ok, error }

class ControlHorarioState extends Equatable {
  const ControlHorarioState({
    this.status = ControlHorarioStatus.inicial,
    this.periodo,
    this.desde,
    this.hasta,
    this.error,
    this.operacion = OperacionStatus.ninguna,
    this.operacionMensaje,
  });

  final ControlHorarioStatus status;

  /// Último cálculo (se conserva durante las recargas)
  final ControlHorarioPeriodo? periodo;
  final DateTime? desde;
  final DateTime? hasta;
  final String? error;
  final OperacionStatus operacion;
  final String? operacionMensaje;

  bool get recargando => status == ControlHorarioStatus.cargando && periodo != null;

  ControlHorarioState copyWith({
    ControlHorarioStatus? status,
    ControlHorarioPeriodo? periodo,
    DateTime? desde,
    DateTime? hasta,
    String? error,
    OperacionStatus? operacion,
    String? operacionMensaje,
  }) {
    return ControlHorarioState(
      status: status ?? this.status,
      periodo: periodo ?? this.periodo,
      desde: desde ?? this.desde,
      hasta: hasta ?? this.hasta,
      error: error,
      operacion: operacion ?? OperacionStatus.ninguna,
      operacionMensaje: operacionMensaje,
    );
  }

  @override
  List<Object?> get props => <Object?>[status, periodo, desde, hasta, error, operacion, operacionMensaje];
}
