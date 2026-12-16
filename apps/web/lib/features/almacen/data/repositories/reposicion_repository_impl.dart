import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:flutter/foundation.dart';

/// Pass-through al datasource de reposición del core.
///
/// Se registra a mano en `initializeDependencies()` (sin anotación injectable).
class ReposicionRepositoryImpl implements ReposicionRepository {
  ReposicionRepositoryImpl()
      : _dataSource = ReposicionDataSourceFactory.createSupabase(),
        _almacenes = AlmacenDataSourceFactory.createSupabase();

  final ReposicionDataSource _dataSource;
  final AlmacenDataSource _almacenes;

  @override
  Future<List<SolicitudReposicionEntity>> getSolicitudes({EstadoSolicitudReposicion? estado, int limite = 200}) {
    debugPrint('📦 ReposicionRepository: solicitudes (estado: ${estado?.valor ?? 'todas'})');
    return _dataSource.getSolicitudes(estado: estado, limite: limite);
  }

  @override
  Future<List<LoteVehiculoEntity>> getLotesLinea(String stockVehiculoId) =>
      _dataSource.getLotesLinea(stockVehiculoId);

  @override
  Future<List<LoteAlmacenEntity>> getLotesAlmacen(String productoId) => _dataSource.getLotesAlmacen(productoId);

  @override
  Future<List<LoteVehiculoEntity>> getLotesVehiculo(String vehiculoId) {
    debugPrint('📦 ReposicionRepository: lotes del vehículo $vehiculoId');
    return _dataSource.getLotesVehiculo(vehiculoId);
  }

  @override
  Future<List<AlmacenEntity>> getAlmacenesDestino() async {
    final List<AlmacenEntity> todos = await _almacenes.getAll();
    return todos.where((AlmacenEntity a) => a.tipo != TipoAlmacen.vehiculo).toList();
  }

  @override
  Future<void> transferirEntreVehiculos({
    required String loteId,
    required String vehiculoDestinoId,
    required int cantidad,
    String? motivo,
  }) {
    debugPrint('📦 ReposicionRepository: traspaso de $cantidad uds del lote $loteId a $vehiculoDestinoId');
    return _dataSource.transferirEntreVehiculos(
      loteId: loteId,
      vehiculoDestinoId: vehiculoDestinoId,
      cantidad: cantidad,
      motivo: motivo,
    );
  }

  @override
  Future<void> devolverAAlmacen({required String loteId, required String almacenId, required int cantidad, String? motivo}) {
    debugPrint('📦 ReposicionRepository: devolución de $cantidad uds del lote $loteId al almacén $almacenId');
    return _dataSource.devolverAAlmacen(loteId: loteId, almacenId: almacenId, cantidad: cantidad, motivo: motivo);
  }

  @override
  Future<void> servir({
    required String solicitudId,
    required String stockId,
    required int cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  }) {
    debugPrint('📦 ReposicionRepository: servir $solicitudId desde $stockId ($cantidad uds)');
    return _dataSource.servir(
      solicitudId: solicitudId,
      stockId: stockId,
      cantidad: cantidad,
      motivoNoFefo: motivoNoFefo,
      retirarCaducado: retirarCaducado,
    );
  }

  @override
  Future<void> rechazar({required String solicitudId, required String motivo}) {
    debugPrint('📦 ReposicionRepository: rechazar $solicitudId');
    return _dataSource.rechazar(solicitudId: solicitudId, motivo: motivo);
  }

  @override
  Future<void> atenderSinAlmacen({required String solicitudId, required String nota}) {
    debugPrint('📦 ReposicionRepository: atender sin almacén $solicitudId');
    return _dataSource.atenderSinAlmacen(solicitudId: solicitudId, nota: nota);
  }

  @override
  Future<List<BotellaOxigenoEntity>> getEstadoOxigeno(String vehiculoId) {
    debugPrint('📦 ReposicionRepository: estado de oxígeno de $vehiculoId');
    return _dataSource.getEstadoOxigeno(vehiculoId);
  }

  @override
  Future<List<BotellaOxigenoEntity>> getEstadoOxigenoFlota() {
    debugPrint('📦 ReposicionRepository: estado de oxígeno de la flota');
    return _dataSource.getEstadoOxigenoFlota();
  }

  @override
  Future<ResultadoRecepcionCompra> recepcionarCompra({
    String? proveedorId,
    String? numeroFactura,
    DateTime? fechaFactura,
    required List<LineaRecepcionCompra> lineas,
    String? observaciones,
  }) {
    debugPrint('📦 ReposicionRepository: recepción de compra (${lineas.length} líneas)');
    return _dataSource.recepcionarCompra(
      proveedorId: proveedorId,
      numeroFactura: numeroFactura,
      fechaFactura: fechaFactura,
      lineas: lineas,
      observaciones: observaciones,
    );
  }

  @override
  Future<List<ItemChecklistProductoEntity>> getItemsChecklistProducto() => _dataSource.getItemsChecklistProducto();

  @override
  Future<void> enlazarItemChecklist({required String itemId, String? productoId}) =>
      _dataSource.enlazarItemChecklist(itemId: itemId, productoId: productoId);

  @override
  Future<List<ProductoCatalogoEntity>> getCatalogoProductos() => _dataSource.getCatalogoProductos();
}
