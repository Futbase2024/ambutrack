import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/pedido_material_repository.dart';

/// Pass-through a los datasources de equipamiento y reposición del core
class PedidoMaterialRepositoryImpl implements PedidoMaterialRepository {
  PedidoMaterialRepositoryImpl()
    : _equipamiento = EquipamientoVehiculoDataSourceFactory.createSupabase(),
      _reposicion = ReposicionDataSourceFactory.createSupabase();

  final EquipamientoVehiculoDataSource _equipamiento;
  final ReposicionDataSource _reposicion;

  @override
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId) {
    debugPrint('📦 [PedidoMaterialRepository] Dotación de $vehiculoId');
    return _equipamiento.getDotacion(vehiculoId);
  }

  @override
  Future<List<ProductoCatalogoEntity>> getCatalogo() => _reposicion.getCatalogoProductos();

  @override
  Future<ResultadoPedidoReposicion> enviarPedido({
    required String vehiculoId,
    required List<LineaPedidoReposicion> lineas,
    String? observaciones,
  }) {
    debugPrint('📦 [PedidoMaterialRepository] Enviando pedido de ${lineas.length} líneas');
    return _reposicion.solicitarPedido(vehiculoId: vehiculoId, lineas: lineas, observaciones: observaciones);
  }
}
