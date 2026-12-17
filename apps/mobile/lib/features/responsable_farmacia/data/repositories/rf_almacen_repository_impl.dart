import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/rf_almacen_repository.dart';

/// Pass-through a los datasources de stock de almacén y productos del core
class RfAlmacenRepositoryImpl implements RfAlmacenRepository {
  RfAlmacenRepositoryImpl()
    : _stock = StockAlmacenDataSourceFactory.createSupabase(),
      _productos = ProductoDataSourceFactory.createSupabase(),
      _jefatura = JefaturaMantenimientoDataSourceFactory.createSupabase(),
      _reposicion = ReposicionDataSourceFactory.createSupabase();

  final StockAlmacenDataSource _stock;
  final ProductoDataSource _productos;
  final JefaturaMantenimientoDataSource _jefatura;
  final ReposicionDataSource _reposicion;

  @override
  Future<List<StockEntity>> getStock() {
    debugPrint('📦 [RfAlmacenRepository] Cargando stock de almacén');
    return _stock.getAll();
  }

  @override
  Future<List<ProductoEntity>> getProductos() => _productos.getAll();

  @override
  Future<ResultadoRecepcionCompra> registrarEntrada(LineaRecepcionCompra linea) {
    debugPrint('📦 [RfAlmacenRepository] Entrada de ${linea.cantidad} uds de ${linea.productoId}');
    return _reposicion.recepcionarCompra(lineas: <LineaRecepcionCompra>[linea]);
  }

  @override
  Future<void> darDeBaja({required String stockId, int? cantidad, String? motivo}) {
    debugPrint('📦 [RfAlmacenRepository] Baja del lote de almacén $stockId');
    return _reposicion.bajaStockAlmacen(stockId: stockId, cantidad: cantidad, motivo: motivo);
  }

  @override
  Future<List<MovimientoAlmacenEntity>> getMovimientos() => _jefatura.getMovimientosAlmacen();
}
