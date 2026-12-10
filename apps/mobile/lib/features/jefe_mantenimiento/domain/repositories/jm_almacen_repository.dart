import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Stock del almacén para el jefe de mantenimiento
abstract class JmAlmacenRepository {
  /// Líneas de stock (lote, caducidad, cantidades) de los almacenes de la empresa
  Future<List<StockEntity>> getStock();

  /// Catálogo de productos (para mostrar nombres)
  Future<List<ProductoEntity>> getProductos();

  // La transferencia a vehículo (con FEFO) está en JmReposicionRepository

  /// Últimos movimientos que entran o salen del almacén
  Future<List<MovimientoAlmacenEntity>> getMovimientos();
}
