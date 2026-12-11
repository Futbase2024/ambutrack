import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Material usado en un servicio: se descuenta de la dotación del vehículo y puede pedir reposición
abstract class ConsumoMaterialRepository {
  /// Dotación del vehículo (vista `v_stock_vehiculo_estado`)
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId);

  /// Material ya registrado en el traslado, agregado por producto
  Future<List<ConsumoMaterialEntity>> getConsumo(String trasladoId);

  /// Registra el consumo (FEFO) y, si [pedirReposicion], crea un pedido a farmacia con causa `consumo`
  Future<ResultadoConsumoServicio> registrar({
    required String trasladoId,
    required List<LineaConsumoServicio> lineas,
    required bool pedirReposicion,
    String? observaciones,
  });
}
