import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Stock del almacén para el responsable de farmacia y material
abstract class RfAlmacenRepository {
  /// Líneas de stock (lote, caducidad, cantidades) de los almacenes de la empresa
  Future<List<StockEntity>> getStock();

  /// Catálogo de productos (para mostrar nombres)
  Future<List<ProductoEntity>> getProductos();

  // La transferencia a vehículo (con FEFO) está en RfReposicionRepository

  /// Entrada de material al almacén de la empresa (una línea de recepción)
  Future<ResultadoRecepcionCompra> registrarEntrada(LineaRecepcionCompra linea);

  /// Baja de unidades de un lote del almacén (caducado o roto); sin [cantidad], todas las libres
  Future<void> darDeBaja({required String stockId, int? cantidad, String? motivo});

  /// Últimos movimientos que entran o salen del almacén
  Future<List<MovimientoAlmacenEntity>> getMovimientos();
}
