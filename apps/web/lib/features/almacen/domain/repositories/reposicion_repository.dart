import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Solicitudes de reposición de material de los vehículos y lotes del almacén (FEFO)
abstract class ReposicionRepository {
  /// Solicitudes visibles, opcionalmente filtradas por estado
  Future<List<SolicitudReposicionEntity>> getSolicitudes({EstadoSolicitudReposicion? estado, int limite = 200});

  /// Lotes del almacén con unidades para un producto, en orden FEFO
  /// Lotes de una línea de dotación del vehículo (los que antes caducan primero)
  Future<List<LoteVehiculoEntity>> getLotesLinea(String stockVehiculoId);

  Future<List<LoteAlmacenEntity>> getLotesAlmacen(String productoId);

  /// Todos los lotes con unidades de un vehículo
  Future<List<LoteVehiculoEntity>> getLotesVehiculo(String vehiculoId);

  /// Almacenes físicos activos (sin los almacenes asociados a vehículos)
  Future<List<AlmacenEntity>> getAlmacenesDestino();

  /// Vehículo → vehículo conservando lote y caducidad
  Future<void> transferirEntreVehiculos({
    required String loteId,
    required String vehiculoDestinoId,
    required int cantidad,
    String? motivo,
  });

  /// Vehículo → almacén (no admite lotes caducados)
  Future<void> devolverAAlmacen({required String loteId, required String almacenId, required int cantidad, String? motivo});

  Future<void> servir({
    required String solicitudId,
    required String stockId,
    required int cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  });

  Future<void> rechazar({required String solicitudId, required String motivo});

  /// Servida sin mover stock del almacén (p. ej. cambio de botella de oxígeno por el proveedor)
  Future<void> atenderSinAlmacen({required String solicitudId, required String nota});

  /// Botellas de oxígeno del vehículo con su última lectura (registrada desde el móvil)
  Future<List<BotellaOxigenoEntity>> getEstadoOxigeno(String vehiculoId);

  /// Botellas de oxígeno de toda la flota activa con matrícula y última lectura
  Future<List<BotellaOxigenoEntity>> getEstadoOxigenoFlota();

  /// Recepción de una compra con varias líneas; devuelve el número de entrada (ENT-AAAA-NNNNN)
  Future<ResultadoRecepcionCompra> recepcionarCompra({
    String? proveedorId,
    String? numeroFactura,
    DateTime? fechaFactura,
    required List<LineaRecepcionCompra> lineas,
    String? observaciones,
  });

  /// Ítems de la plantilla de checklist con su producto enlazado
  Future<List<ItemChecklistProductoEntity>> getItemsChecklistProducto();

  /// Enlaza o desenlaza (null) un ítem de checklist con un producto
  Future<void> enlazarItemChecklist({required String itemId, String? productoId});

  /// Productos activos del catálogo
  Future<List<ProductoCatalogoEntity>> getCatalogoProductos();
}
