import 'package:equatable/equatable.dart';

/// Mensaje predefinido que el conductor envía a coordinación cuando no puede
/// realizar un servicio (tabla `tmotivos_incidencia_traslado`)
class MotivoIncidenciaTrasladoEntity extends Equatable {
  const MotivoIncidenciaTrasladoEntity({
    required this.id,
    required this.codigo,
    required this.mensaje,
    this.requiereNota = false,
    this.orden = 0,
    this.activo = true,
  });

  final String id;

  /// Identificador estable (p. ej. `no_contesta`)
  final String codigo;

  /// Texto que verá coordinación
  final String mensaje;

  /// Si `true`, el conductor debe escribir una nota obligatoriamente
  final bool requiereNota;

  final int orden;
  final bool activo;

  MotivoIncidenciaTrasladoEntity copyWith({
    String? id,
    String? codigo,
    String? mensaje,
    bool? requiereNota,
    int? orden,
    bool? activo,
  }) {
    return MotivoIncidenciaTrasladoEntity(
      id: id ?? this.id,
      codigo: codigo ?? this.codigo,
      mensaje: mensaje ?? this.mensaje,
      requiereNota: requiereNota ?? this.requiereNota,
      orden: orden ?? this.orden,
      activo: activo ?? this.activo,
    );
  }

  @override
  List<Object?> get props => <Object?>[id, codigo, mensaje, requiereNota, orden, activo];
}
