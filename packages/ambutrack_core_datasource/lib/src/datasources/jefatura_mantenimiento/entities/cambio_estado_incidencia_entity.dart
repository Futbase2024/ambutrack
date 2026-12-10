import 'package:equatable/equatable.dart';

import '../../incidencias_vehiculo/entities/incidencia_vehiculo_entity.dart';

/// Paso de la línea de tiempo de una incidencia: a qué estado pasó, cuándo y quién
class CambioEstadoIncidenciaEntity extends Equatable {
  const CambioEstadoIncidenciaEntity({required this.estado, required this.fecha, this.usuarioNombre});

  final EstadoIncidencia estado;
  final DateTime fecha;

  /// Nombre en mayúsculas de quien hizo el cambio
  final String? usuarioNombre;

  @override
  List<Object?> get props => <Object?>[estado, fecha, usuarioNombre];
}
