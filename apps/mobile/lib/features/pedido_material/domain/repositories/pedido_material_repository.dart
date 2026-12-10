import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Pedido de material de la ambulancia: dotación, catálogo y envío de varias líneas a farmacia
abstract class PedidoMaterialRepository {
  /// Dotación del vehículo (vista `v_stock_vehiculo_estado`)
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId);

  /// Productos activos del catálogo
  Future<List<ProductoCatalogoEntity>> getCatalogo();

  /// Envía el pedido; las líneas con solicitud pendiente se omiten
  Future<ResultadoPedidoReposicion> enviarPedido({
    required String vehiculoId,
    required List<LineaPedidoReposicion> lineas,
    String? observaciones,
  });
}
