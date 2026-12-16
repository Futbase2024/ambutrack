import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Adónde va el material que sale de un vehículo
enum DestinoMovimiento { vehiculo, almacen }

/// Motivos predefinidos al sacar material de un vehículo
enum MotivoMovimiento {
  redistribucion('Redistribución entre vehículos'),
  fueraServicio('Vehículo en taller o fuera de servicio'),
  sobrante('Material sobrante en el vehículo'),
  otro('Otro');

  const MotivoMovimiento(this.label);

  final String label;
}

/// Lote de un vehículo que se puede mover, con la cantidad elegida
class LoteMovible extends Equatable {
  const LoteMovible({required this.lote, required this.linea, this.cantidad = 0, this.incluido = false});

  final LoteVehiculoEntity lote;

  /// Línea de dotación a la que pertenece el lote (producto, sección)
  final StockVehiculoEntity linea;

  /// Unidades a mover
  final int cantidad;
  final bool incluido;

  String get productoNombre => linea.productoNombre ?? linea.nombreComercial ?? 'Producto';

  /// Los caducados no se mueven: se dan de baja
  bool get caducado => lote.caducado;

  LoteMovible copyWith({int? cantidad, bool? incluido}) {
    return LoteMovible(
      lote: lote,
      linea: linea,
      cantidad: cantidad ?? this.cantidad,
      incluido: incluido ?? this.incluido,
    );
  }

  @override
  List<Object?> get props => <Object?>[lote.id, cantidad, incluido];
}

/// Resultado de mover un lote
class MovimientoLoteResultado extends Equatable {
  const MovimientoLoteResultado({required this.item, this.error});

  final LoteMovible item;

  /// Mensaje de error (null si fue bien)
  final String? error;

  bool get ok => error == null;

  @override
  List<Object?> get props => <Object?>[item, error];
}
