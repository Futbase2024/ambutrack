import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Línea de stock de almacén con el nombre y la categoría del producto
class RfLineaStock extends Equatable {
  const RfLineaStock({required this.stock, required this.producto, this.categoria, this.codigoNacional});

  final StockEntity stock;
  final String producto;
  final CategoriaProducto? categoria;

  /// CN del medicamento formateado (652437.4) o null
  final String? codigoNacional;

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

  bool get caducado => (diasCaducidad ?? 0) < 0;

  /// Requiere atención: stock bajo o caduca en ≤30 días (o caducado)
  bool get requiereAtencion => stockBajo || (diasCaducidad != null && diasCaducidad! <= 30);

  /// Unidades libres (sin las reservadas por solicitudes preparadas)
  int get disponible => stock.cantidadDisponible.floor();

  @override
  List<Object?> get props => <Object?>[stock, producto, categoria, codigoNacional];
}

/// Une líneas de stock con los nombres (en MAYÚSCULAS) y categorías de producto
List<RfLineaStock> lineasStock(List<StockEntity> stock, List<ProductoEntity> productos) {
  final Map<String, ProductoEntity> porId = <String, ProductoEntity>{for (final ProductoEntity p in productos) p.id: p};
  return stock
      .where((StockEntity s) => s.activo)
      .map(
        (StockEntity s) => RfLineaStock(
          stock: s,
          producto: porId[s.idProducto]?.nombre.toUpperCase() ?? 'PRODUCTO',
          categoria: porId[s.idProducto]?.categoria,
          codigoNacional: porId[s.idProducto]?.codigoNacionalFormateado,
        ),
      )
      .toList()
    ..sort((RfLineaStock a, RfLineaStock b) => a.producto.compareTo(b.producto));
}
