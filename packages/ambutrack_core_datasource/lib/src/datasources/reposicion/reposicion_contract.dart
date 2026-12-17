import 'entities/botella_oxigeno_entity.dart';
import 'entities/control_material_entity.dart';
import 'entities/lote_vehiculo_entity.dart';
import 'entities/pedido_reposicion_entity.dart';
import 'entities/solicitud_reposicion_entity.dart';

/// Error de una operación de reposición.
///
/// [requiereMotivoFefo] es true cuando se eligió un lote que no es el que antes caduca y falta el motivo.
class ReposicionException implements Exception {
  const ReposicionException(this.mensaje, {this.requiereMotivoFefo = false});

  final String mensaje;
  final bool requiereMotivoFefo;

  @override
  String toString() => mensaje;
}

/// Lotes por línea de dotación, FEFO, reponer/devolver y solicitudes de reposición
abstract class ReposicionDataSource {
  // ---------------------------------------------------------------- Lotes
  /// Lotes de una línea de `stock_vehiculo` (los que antes caducan primero)
  Future<List<LoteVehiculoEntity>> getLotesLinea(String stockVehiculoId);

  /// Todos los lotes con unidades de un vehículo (de todas sus líneas), los que antes caducan primero
  Future<List<LoteVehiculoEntity>> getLotesVehiculo(String vehiculoId);

  /// Lotes del almacén con unidades para un producto, en orden FEFO (el primero válido lleva `esFefo`)
  Future<List<LoteAlmacenEntity>> getLotesAlmacen(String productoId);

  /// Almacén → vehículo. Si el lote no es FEFO hace falta [motivoNoFefo]
  Future<void> transferirLote({
    required String stockId,
    required String vehiculoId,
    required int cantidad,
    String? motivo,
    String? motivoNoFefo,
  });

  /// Baja del lote (caducado) + entrada desde el almacén, todo o nada
  Future<void> reponerLote({required String loteId, required String stockId, int? cantidad, String? motivoNoFefo});

  /// Vehículo → almacén (no admite lotes caducados)
  Future<void> devolverAAlmacen({required String loteId, required String almacenId, int? cantidad, String? motivo});

  /// Vehículo → vehículo conservando lote y caducidad (no admite lotes caducados)
  Future<void> transferirEntreVehiculos({
    required String loteId,
    required String vehiculoDestinoId,
    int? cantidad,
    String? motivo,
  });

  /// Baja de unidades de un lote (caducado → movimiento `caducidad`)
  Future<void> bajaLote({required String loteId, int? cantidad, String? motivo});

  /// Alta de unidades en el vehículo sin pasar por almacén
  Future<Map<String, dynamic>> registrarLote({
    required String vehiculoId,
    required String productoId,
    required int cantidad,
    String? lote,
    DateTime? fechaCaducidad,
    String? motivo,
  });

  /// Corrige lote, caducidad o cantidad de un lote concreto
  Future<void> editarLote({required String loteId, String? lote, DateTime? fechaCaducidad, required int cantidad});

  // ---------------------------------------------------------- Solicitudes
  /// Crea una solicitud y avisa a los jefes de mantenimiento. Devuelve su id
  Future<String> solicitar({
    required String vehiculoId,
    required String productoId,
    required int cantidad,
    required CausaReposicion causa,
    String? observaciones,
    String? loteVehiculoId,
  });

  /// Solicitudes visibles (las propias o todas si es personal de almacén)
  Future<List<SolicitudReposicionEntity>> getSolicitudes({
    EstadoSolicitudReposicion? estado,
    String? solicitadoPor,
    int limite = 100,
  });

  /// Sirve la solicitud desde un lote del almacén (FEFO; motivo si se elige otro)
  Future<void> servir({
    required String solicitudId,
    required String stockId,
    int? cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  });

  /// Prepara la solicitud: reserva [cantidad] del lote del almacén (FEFO; motivo si se elige otro)
  Future<void> preparar({
    required String solicitudId,
    required String stockId,
    int? cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  });

  /// Entrega una solicitud preparada: mueve al vehículo el lote y las unidades reservadas
  Future<void> entregar(String solicitudId);

  Future<void> rechazar({required String solicitudId, required String motivo});

  Future<void> anular(String solicitudId);

  /// Cambia una botella de gas del vehículo: la vacía va a recarga, entra una llena del almacén,
  /// se registra al 100 % y se cierra la solicitud de oxígeno bajo si la había
  Future<void> cambiarBotella({
    required String stockVehiculoId,
    required int posicion,
    required String stockId,
    String? motivoNoFefo,
  });

  /// Da de baja unidades de un lote del almacén (caducado o roto). Sin [cantidad], todas las libres
  Future<void> bajaStockAlmacen({required String stockId, int? cantidad, String? motivo});

  /// Marca la solicitud como servida sin movimiento de almacén (p. ej. cambio de botella por el proveedor)
  Future<void> atenderSinAlmacen({required String solicitudId, required String nota});

  // --------------------------------------------------------------- Pedidos
  /// Pide varias líneas a la vez. Las que ya tienen una solicitud pendiente se omiten y se informan
  Future<ResultadoPedidoReposicion> solicitarPedido({
    required String vehiculoId,
    required List<LineaPedidoReposicion> lineas,
    String? observaciones,
  });

  /// Productos activos del catálogo (orden alfabético)
  Future<List<ProductoCatalogoEntity>> getCatalogoProductos();

  // --------------------------------------------------------------- Oxígeno
  /// Botellas de gas medicinal del vehículo con su última lectura
  Future<List<BotellaOxigenoEntity>> getEstadoOxigeno(String vehiculoId);

  /// Botellas de todos los vehículos activos de la empresa, con matrícula y última lectura
  Future<List<BotellaOxigenoEntity>> getEstadoOxigenoFlota();

  /// Guarda niveles; las botellas al umbral o por debajo generan una solicitud `oxigeno_bajo`
  Future<ResultadoLecturasOxigeno> registrarOxigeno({
    required String vehiculoId,
    required List<LecturaOxigeno> lecturas,
  });

  // --------------------------------------------------------------- Consumo, recepción y checklist (Fase 4)
  /// Descuenta por FEFO el material usado en un traslado; con [pedirReposicion] crea un pedido con causa `consumo`
  Future<ResultadoConsumoServicio> consumirMaterialServicio({
    required String trasladoId,
    required List<LineaConsumoServicio> lineas,
    bool pedirReposicion = true,
    String? observaciones,
  });

  /// Material ya consumido en el traslado, agregado por producto
  Future<List<ConsumoMaterialEntity>> getConsumoTraslado(String trasladoId);

  /// Recepción de una compra con varias líneas en el almacén de la empresa (solo farmacia o administración)
  Future<ResultadoRecepcionCompra> recepcionarCompra({
    String? proveedorId,
    String? numeroFactura,
    DateTime? fechaFactura,
    required List<LineaRecepcionCompra> lineas,
    String? observaciones,
  });

  /// Ítems activos de la plantilla de checklist con su producto enlazado
  Future<List<ItemChecklistProductoEntity>> getItemsChecklistProducto();

  /// Enlaza (o desenlaza con null) un ítem de checklist con un producto (solo administración)
  Future<void> enlazarItemChecklist({required String itemId, String? productoId});
}
