import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/rf_almacen_repository.dart';

/// Pass-through a los datasources de stock de almacén y productos del core
class RfAlmacenRepositoryImpl implements RfAlmacenRepository {
  RfAlmacenRepositoryImpl()
    : _stock = StockAlmacenDataSourceFactory.createSupabase(),
      _productos = ProductoDataSourceFactory.createSupabase(),
      _jefatura = JefaturaMantenimientoDataSourceFactory.createSupabase();

  final StockAlmacenDataSource _stock;
  final ProductoDataSource _productos;
  final JefaturaMantenimientoDataSource _jefatura;

  @override
  Future<List<StockEntity>> getStock() {
    debugPrint('📦 [RfAlmacenRepository] Cargando stock de almacén');
    return _stock.getAll();
  }

  @override
  Future<List<ProductoEntity>> getProductos() => _productos.getAll();

  @override
  Future<List<MovimientoAlmacenEntity>> getMovimientos() => _jefatura.getMovimientosAlmacen();
}
