import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Motivos predefinidos de una transferencia almacén → vehículo
enum MotivoTransferencia {
  reposicionDotacion('Reposición de dotación'),
  sustitucionCaducado('Sustitución de material caducado'),
  consumoServicio('Reposición por consumo en servicio'),
  otro('Otro');

  const MotivoTransferencia(this.label);

  final String label;
}

/// Situación de un vehículo respecto a un producto (destino de una transferencia)
class DestinoVehiculo extends Equatable {
  const DestinoVehiculo({required this.vehiculo, this.linea});

  final VehiculoEntity vehiculo;

  /// Línea de dotación del producto en el vehículo (null si no lo lleva)
  final StockVehiculoEntity? linea;

  int get actual => linea?.cantidadActual ?? 0;
  int get requerido => linea?.cantidadMinima ?? 0;
  int get faltan => (requerido - actual).clamp(0, 1 << 30);
  bool get llevaProducto => linea != null;
  bool get completo => llevaProducto && requerido > 0 && faltan == 0;

  /// La línea tiene algún lote caducado o a menos de 30 días
  bool get avisoCaducidad {
    final String? e = linea?.estadoCaducidad;
    return e == 'caducado' || e == 'critico' || e == 'proximo';
  }

  /// Avance de la dotación (0..1) o null si no hay cantidad requerida
  double? get progreso => requerido <= 0 ? null : (actual / requerido).clamp(0, 1).toDouble();

  @override
  List<Object?> get props => <Object?>[vehiculo.id, linea];
}

/// Una transferencia concreta: unidades de un lote del almacén a un vehículo
class TransferenciaItem extends Equatable {
  const TransferenciaItem({
    required this.lote,
    required this.cantidad,
    required this.productoNombre,
    this.unidad,
  });

  final StockEntity lote;
  final int cantidad;
  final String productoNombre;
  final String? unidad;

  @override
  List<Object?> get props => <Object?>[lote.id, cantidad];
}

/// Resultado de ejecutar una transferencia
class TransferenciaResultado extends Equatable {
  const TransferenciaResultado({required this.item, this.error});

  final TransferenciaItem item;

  /// Mensaje de error (null si fue bien)
  final String? error;

  bool get ok => error == null;

  @override
  List<Object?> get props => <Object?>[item, error];
}

/// Línea de dotación del vehículo con lo que se propone reponer desde el almacén
class LineaReposicion extends Equatable {
  const LineaReposicion({
    required this.linea,
    required this.lotesFefo,
    required this.cantidad,
    required this.incluida,
  });

  final StockVehiculoEntity linea;

  /// Lotes del almacén válidos para el producto, en orden FEFO
  final List<StockEntity> lotesFefo;

  /// Unidades a reponer (editable)
  final int cantidad;
  final bool incluida;

  int get faltan => ((linea.cantidadMinima ?? 0) - linea.cantidadActual).clamp(0, 1 << 30);

  /// Unidades disponibles en el almacén para el producto
  int get disponibleAlmacen =>
      lotesFefo.fold<int>(0, (int acc, StockEntity s) => acc + s.cantidadDisponible.floor());

  bool get sinStockAlmacen => disponibleAlmacen <= 0;

  LineaReposicion copyWith({int? cantidad, bool? incluida}) {
    return LineaReposicion(
      linea: linea,
      lotesFefo: lotesFefo,
      cantidad: cantidad ?? this.cantidad,
      incluida: incluida ?? this.incluida,
    );
  }

  @override
  List<Object?> get props => <Object?>[linea.id, cantidad, incluida, lotesFefo];
}
