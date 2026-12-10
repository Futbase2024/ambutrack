import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Stock del almacén para el jefe de mantenimiento
abstract class JmAlmacenRepository {
  /// Líneas de stock (lote, caducidad, cantidades) de los almacenes de la empresa
  Future<List<StockEntity>> getStock();

  /// Catálogo de productos (para mostrar nombres)
  Future<List<ProductoEntity>> getProductos();

  /// Transfiere unidades de un lote al vehículo (RPC `transferir_stock_a_vehiculo`)
  Future<StockEntity> transferirAVehiculo({
    required String idStock,
    required String vehiculoId,
    required int cantidad,
    required String motivo,
  });

  /// Últimos movimientos que entran o salen del almacén
  Future<List<MovimientoAlmacenEntity>> getMovimientos();
}
