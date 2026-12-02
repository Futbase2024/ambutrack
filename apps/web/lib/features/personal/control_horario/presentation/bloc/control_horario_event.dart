import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:equatable/equatable.dart';

/// Quién realiza una corrección (para la auditoría)
class UsuarioAccion extends Equatable {
  const UsuarioAccion({required this.id, required this.nombre});

  final String id;
  final String nombre;

  @override
  List<Object?> get props => <Object?>[id, nombre];
}

sealed class ControlHorarioEvent extends Equatable {
  const ControlHorarioEvent();

  @override
  List<Object?> get props => <Object?>[];
}

/// Carga (o recarga) el rango [desde]-[hasta], ambos incluidos
final class ControlHorarioCargaSolicitada extends ControlHorarioEvent {
  const ControlHorarioCargaSolicitada({required this.desde, required this.hasta});

  final DateTime desde;
  final DateTime hasta;

  @override
  List<Object?> get props => <Object?>[desde, hasta];
}

/// Recalcula el rango actual (p. ej. para refrescar la vista "Hoy")
final class ControlHorarioRefrescado extends ControlHorarioEvent {
  const ControlHorarioRefrescado();
}

/// Añade un fichaje manual a una jornada
final class ControlHorarioFichajeAnadido extends ControlHorarioEvent {
  const ControlHorarioFichajeAnadido({
    required this.jornada,
    required this.tipo,
    required this.fechaHora,
    required this.motivo,
    required this.usuario,
  });

  final JornadaDia jornada;

  /// 'entrada' o 'salida'
  final String tipo;
  final DateTime fechaHora;
  final String motivo;
  final UsuarioAccion usuario;

  @override
  List<Object?> get props => <Object?>[jornada.id, tipo, fechaHora, motivo];
}

/// Anula un fichaje erróneo
final class ControlHorarioFichajeAnulado extends ControlHorarioEvent {
  const ControlHorarioFichajeAnulado({
    required this.jornada,
    required this.registro,
    required this.motivo,
    required this.usuario,
  });

  final JornadaDia jornada;
  final RegistroHorarioEntity registro;
  final String motivo;
  final UsuarioAccion usuario;

  @override
  List<Object?> get props => <Object?>[jornada.id, registro.id, motivo];
}

/// Justifica o descarta una incidencia
final class ControlHorarioIncidenciaResuelta extends ControlHorarioEvent {
  const ControlHorarioIncidenciaResuelta({
    required this.jornada,
    required this.tipo,
    required this.accion,
    required this.motivo,
    required this.usuario,
  });

  final JornadaDia jornada;
  final TipoIncidenciaJornada tipo;

  /// [AccionControlHorario.justificada] o [AccionControlHorario.descartada]
  final AccionControlHorario accion;
  final String motivo;
  final UsuarioAccion usuario;

  @override
  List<Object?> get props => <Object?>[jornada.id, tipo, accion, motivo];
}
