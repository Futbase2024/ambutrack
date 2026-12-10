import 'package:equatable/equatable.dart';

/// Movimiento del almacén para el registro del jefe de mantenimiento
class MovimientoAlmacenEntity extends Equatable {
  const MovimientoAlmacenEntity({
    required this.id,
    required this.tipo,
    required this.productoNombre,
    required this.cantidad,
    required this.saleDelAlmacen,
    required this.fecha,
    this.lote,
    this.vehiculoMatricula,
    this.vehiculoIndicativo,
    this.motivo,
  });

  final String id;

  /// 'entrada', 'salida', 'ajuste', 'caducidad' o 'transferencia'
  final String tipo;
  final String productoNombre;
  final int cantidad;

  /// true si el material sale del almacén (se muestra en negativo)
  final bool saleDelAlmacen;
  final DateTime fecha;
  final String? lote;

  /// Vehículo destino/origen del movimiento, si lo hay
  final String? vehiculoMatricula;
  final String? vehiculoIndicativo;
  final String? motivo;

  @override
  List<Object?> get props => <Object?>[id];
}
