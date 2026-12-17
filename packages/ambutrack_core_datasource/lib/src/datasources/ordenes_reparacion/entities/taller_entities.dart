import 'package:equatable/equatable.dart';

import 'orden_reparacion_enums.dart';

/// Paso de la línea de tiempo de una orden: a qué estado pasó, cuándo y quién
class CambioEstadoOrdenEntity extends Equatable {
  const CambioEstadoOrdenEntity({required this.estado, required this.fecha, this.usuarioNombre});

  final EstadoOrdenReparacion estado;
  final DateTime fecha;

  /// Nombre en mayúsculas de quien hizo el cambio
  final String? usuarioNombre;

  @override
  List<Object?> get props => <Object?>[estado, fecha, usuarioNombre];
}

/// Usuario al que se le pueden asignar órdenes y averías (mecánico o jefe de mantenimiento)
class MecanicoTallerEntity extends Equatable {
  const MecanicoTallerEntity({required this.id, required this.nombre, required this.esMecanico});

  final String id;

  /// Nombre en mayúsculas
  final String nombre;

  /// false = jefe de mantenimiento
  final bool esMecanico;

  @override
  List<Object?> get props => <Object?>[id, nombre, esMecanico];
}
