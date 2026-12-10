import 'package:equatable/equatable.dart';

/// Lote de material dentro de una línea de dotación del vehículo (`stock_vehiculo_lotes`)
class LoteVehiculoEntity extends Equatable {
  const LoteVehiculoEntity({
    required this.id,
    required this.stockVehiculoId,
    required this.cantidad,
    this.lote,
    this.fechaCaducidad,
    this.updatedAt,
  });

  final String id;
  final String stockVehiculoId;
  final int cantidad;
  final String? lote;

  /// Fecha (día) de caducidad, sin zona horaria
  final DateTime? fechaCaducidad;
  final DateTime? updatedAt;

  /// Días hasta la caducidad (negativo si ya caducó); null si no tiene fecha
  int? get diasParaCaducar {
    final DateTime? f = fechaCaducidad;
    if (f == null) {
      return null;
    }
    final DateTime hoy = DateTime.now();
    return DateTime(f.year, f.month, f.day).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
  }

  bool get caducado => (diasParaCaducar ?? 0) < 0;

  @override
  List<Object?> get props => <Object?>[id, stockVehiculoId, cantidad, lote, fechaCaducidad, updatedAt];
}

/// Lote del almacén disponible para transferir, en orden FEFO
class LoteAlmacenEntity extends Equatable {
  const LoteAlmacenEntity({
    required this.stockId,
    required this.almacenId,
    required this.productoId,
    required this.disponible,
    required this.esFefo,
    this.almacenNombre,
    this.lote,
    this.fechaCaducidad,
  });

  /// Id de la fila de `stock`
  final String stockId;
  final String almacenId;
  final String productoId;
  final String? almacenNombre;
  final String? lote;
  final DateTime? fechaCaducidad;

  /// Unidades disponibles (cantidad menos reservada)
  final int disponible;

  /// true si es el lote que antes caduca (el que se preselecciona)
  final bool esFefo;

  bool get caducado {
    final DateTime? f = fechaCaducidad;
    if (f == null) {
      return false;
    }
    final DateTime hoy = DateTime.now();
    return DateTime(f.year, f.month, f.day).isBefore(DateTime(hoy.year, hoy.month, hoy.day));
  }

  @override
  List<Object?> get props => <Object?>[stockId, disponible, esFefo, lote, fechaCaducidad];
}
