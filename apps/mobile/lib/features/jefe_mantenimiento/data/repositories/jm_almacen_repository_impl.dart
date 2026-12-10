import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/jm_almacen_repository.dart';

/// Pass-through a los datasources de stock de almacén y productos del core
class JmAlmacenRepositoryImpl implements JmAlmacenRepository {
  JmAlmacenRepositoryImpl()
    : _stock = StockAlmacenDataSourceFactory.createSupabase(),
      _productos = ProductoDataSourceFactory.createSupabase(),
      _jefatura = JefaturaMantenimientoDataSourceFactory.createSupabase();

  final StockAlmacenDataSource _stock;
  final ProductoDataSource _productos;
  final JefaturaMantenimientoDataSource _jefatura;

  @override
  Future<List<StockEntity>> getStock() {
    debugPrint('📦 [JmAlmacenRepository] Cargando stock de almacén');
    return _stock.getAll();
  }

  @override
  Future<List<ProductoEntity>> getProductos() => _productos.getAll();

  @override
  Future<StockEntity> transferirAVehiculo({
    required String idStock,
    required String vehiculoId,
    required int cantidad,
    required String motivo,
  }) {
    debugPrint('📦 [JmAlmacenRepository] Transfiriendo $cantidad de $idStock a $vehiculoId');
    return _stock.transferirAVehiculo(idStock: idStock, vehiculoId: vehiculoId, cantidad: cantidad, motivo: motivo);
  }

  @override
  Future<List<MovimientoAlmacenEntity>> getMovimientos() => _jefatura.getMovimientosAlmacen();
}
