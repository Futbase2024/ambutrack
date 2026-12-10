import '../../core/base_datasource.dart';
import 'entities/stock_entity.dart';

/// Contrato para el DataSource de stock
abstract class StockDataSource implements BaseDatasource<StockEntity> {
  /// Obtiene el stock de un producto específico
  Future<List<StockEntity>> getByProducto(String productoId);

  /// Obtiene el stock de un almacén específico
  Future<List<StockEntity>> getByAlmacen(String almacenId);

  /// Obtiene el stock de un producto en un almacén específico
  Future<StockEntity?> getByProductoAndAlmacen(
    String idProducto,
    String idAlmacen,
  );

  /// Obtiene el stock por lote
  Future<StockEntity?> getByLote(
    String idProducto,
    String idAlmacen,
    String lote,
  );

  /// Obtiene el stock por número de serie
  Future<StockEntity?> getByNumeroSerie(
    String idProducto,
    String numeroSerie,
  );

  /// Obtiene productos con stock bajo en un almacén
  Future<List<StockEntity>> getStockBajo(String idAlmacen);

  /// Obtiene productos próximos a caducar
  Future<List<StockEntity>> getStockProximoACaducar({int dias = 30});

  /// Ajusta la cantidad de stock
  Future<StockEntity> ajustarCantidad({
    required String idStock,
    required double cantidadAjuste,
    String? motivo,
  });

  /// Reserva una cantidad de stock
  Future<StockEntity> reservarCantidad({
    required String idStock,
    required double cantidad,
  });

  /// Libera cantidad reservada
  Future<StockEntity> liberarReservada({
    required String idStock,
    required double cantidad,
  });

  /// Stream para observar el stock de un almacén
  Stream<List<StockEntity>> watchByAlmacen(String almacenId);

  /// Stream para observar el stock de un producto
  Stream<List<StockEntity>> watchByProducto(String idProducto);

  /// Transfiere unidades de un lote del almacén a un vehículo (RPC `fn_transferir_lote_a_vehiculo`).
  ///
  /// - Lote y caducidad se toman de la fila de stock origen y pasan a los lotes de la línea del vehículo.
  /// - FEFO: si hay otro lote que caduca antes, [motivoNoFefo] es obligatorio (si falta, lanza
  ///   `ReposicionException` con `requiereMotivoFefo`).
  /// - Registra el movimiento de tipo `transferencia`.
  ///
  /// Retorna el stock actualizado del almacén
  Future<StockEntity> transferirAVehiculo({
    required String idStock,
    required String vehiculoId,
    required int cantidad,
    required String motivo,
    String? motivoNoFefo,
  });
}
