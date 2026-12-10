import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Línea de stock de almacén con el nombre del producto
class RfLineaStock extends Equatable {
  const RfLineaStock({required this.stock, required this.producto});

  final StockEntity stock;
  final String producto;

  bool get stockBajo => stock.cantidadMinima > 0 && stock.bajoCantidadMinima;

  /// Días hasta caducar (null si no caduca)
  int? get diasCaducidad {
    final DateTime? f = stock.fechaCaducidad;
    if (f == null) {
      return null;
    }
    final DateTime hoy = DateTime.now();
    return DateTime(f.year, f.month, f.day).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
  }

  /// Requiere atención: stock bajo o caduca en ≤30 días (o caducado)
  bool get requiereAtencion => stockBajo || (diasCaducidad != null && diasCaducidad! <= 30);

  @override
  List<Object?> get props => <Object?>[stock, producto];
}

/// Une líneas de stock con los nombres de producto (en MAYÚSCULAS)
List<RfLineaStock> lineasStock(List<StockEntity> stock, List<ProductoEntity> productos) {
  final Map<String, String> nombres = <String, String>{
    for (final ProductoEntity p in productos) p.id: p.nombre.toUpperCase(),
  };
  return stock
      .where((StockEntity s) => s.activo)
      .map((StockEntity s) => RfLineaStock(stock: s, producto: nombres[s.idProducto] ?? 'PRODUCTO'))
      .toList()
    ..sort((RfLineaStock a, RfLineaStock b) => a.producto.compareTo(b.producto));
}
