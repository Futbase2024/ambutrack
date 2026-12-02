import 'package:equatable/equatable.dart';

/// Tipo de acción registrada en la auditoría del control horario
enum AccionControlHorario {
  /// Se añadió un fichaje manual (entrada o salida)
  correccionAlta('correccion_alta', 'Fichaje añadido'),

  /// Se anuló un fichaje (queda inactivo, nunca se borra)
  correccionAnulacion('correccion_anulacion', 'Fichaje anulado'),

  /// Incidencia justificada (p. ej. ausencia no registrada)
  justificada('justificada', 'Justificada'),

  /// Incidencia revisada y descartada
  descartada('descartada', 'Descartada');

  const AccionControlHorario(this.valor, this.etiqueta);

  final String valor;
  final String etiqueta;

  static AccionControlHorario desde(String valor) =>
      values.firstWhere((AccionControlHorario a) => a.valor == valor, orElse: () => descartada);
}

/// Registro inmutable de auditoría del control horario (`control_horario_acciones`)
class ControlHorarioAccionEntity extends Equatable {
  const ControlHorarioAccionEntity({
    required this.id,
    required this.personalId,
    required this.fecha,
    required this.accion,
    required this.motivo,
    this.tipoIncidencia,
    this.registroId,
    this.datos,
    this.usuarioId,
    this.usuarioNombre,
    this.createdAt,
  });

  final String id;
  final String personalId;

  /// Día de la jornada afectada
  final DateTime fecha;
  final AccionControlHorario accion;
  final String motivo;

  /// Incidencia a la que responde (p. ej. `sin_salida`), si aplica
  final String? tipoIncidencia;

  /// Fichaje creado o anulado, si aplica
  final String? registroId;

  /// Datos adicionales (hora del fichaje, tipo...)
  final Map<String, dynamic>? datos;
  final String? usuarioId;
  final String? usuarioNombre;
  final DateTime? createdAt;

  @override
  List<Object?> get props => <Object?>[
        id,
        personalId,
        fecha,
        accion,
        motivo,
        tipoIncidencia,
        registroId,
        datos,
        usuarioId,
        usuarioNombre,
        createdAt,
      ];
}
