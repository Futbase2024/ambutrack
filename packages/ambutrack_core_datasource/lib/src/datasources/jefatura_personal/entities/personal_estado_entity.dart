import 'package:equatable/equatable.dart';

/// Situación de un trabajador en este momento
enum EstadoPersonalHoy {
  enTurno('en_turno'),
  ausente('ausente'),
  libre('libre');

  const EstadoPersonalHoy(this.valor);

  final String valor;

  static EstadoPersonalHoy desde(String? valor) => EstadoPersonalHoy.values.firstWhere(
        (EstadoPersonalHoy e) => e.valor == valor,
        orElse: () => EstadoPersonalHoy.libre,
      );
}

/// Trabajador de la plantilla con su estado de hoy (RPC `fn_jp_estado_personal`)
class PersonalEstadoEntity extends Equatable {
  const PersonalEstadoEntity({
    required this.personalId,
    required this.nombre,
    required this.estado,
    this.apellidos,
    this.categoria,
    this.telefono,
    this.email,
    this.detalle,
    this.esPropio = false,
    this.base,
  });

  final String personalId;
  final String nombre;
  final String? apellidos;
  final String? categoria;
  final String? telefono;
  final String? email;
  final EstadoPersonalHoy estado;

  /// Matrícula si está en turno; motivo si está ausente
  final String? detalle;
  final bool esPropio;

  /// Base asignada al trabajador
  final String? base;

  String get nombreCompleto => <String?>[nombre, apellidos].whereType<String>().join(' ').trim();

  @override
  List<Object?> get props => <Object?>[personalId, estado, detalle];
}
