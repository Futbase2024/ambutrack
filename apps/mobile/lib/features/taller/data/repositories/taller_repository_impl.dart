import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/taller_repository.dart';

/// Pass-through a los datasources del core (órdenes, catálogo de repuestos y talleres)
class TallerRepositoryImpl implements TallerRepository {
  TallerRepositoryImpl()
    : _ordenes = OrdenesReparacionDataSourceFactory.createSupabase(),
      _catalogo = RepuestosTallerDataSourceFactory.createSupabase(),
      _talleres = TalleresDataSourceFactory.createSupabase();

  final OrdenesReparacionDataSource _ordenes;
  final RepuestosTallerDataSource _catalogo;
  final TalleresDataSource _talleres;

  @override
  Future<List<OrdenReparacionEntity>> getOrdenes() {
    debugPrint('📦 [TallerRepository] Cargando órdenes');
    return _ordenes.getAll();
  }

  @override
  Future<OrdenReparacionEntity?> getOrden(String id) => _ordenes.getById(id);

  @override
  Future<List<OrdenReparacionEntity>> getOrdenesDeVehiculo(String vehiculoId) => _ordenes.getByVehiculo(vehiculoId);

  @override
  Future<OrdenReparacionEntity> crearOrden(OrdenReparacionEntity orden) {
    debugPrint('📦 [TallerRepository] Creando orden (vehículo ${orden.vehiculoId})');
    return _ordenes.create(orden);
  }

  @override
  Future<OrdenReparacionEntity> actualizarOrden(OrdenReparacionEntity orden) {
    debugPrint('📦 [TallerRepository] Actualizando orden ${orden.id}');
    return _ordenes.update(orden);
  }

  @override
  Future<OrdenReparacionEntity> cambiarEstado(String id, EstadoOrdenReparacion estado) {
    debugPrint('📦 [TallerRepository] Orden $id → ${estado.value}');
    return _ordenes.cambiarEstado(id, estado);
  }

  @override
  Future<List<CambioEstadoOrdenEntity>> getHistorial(String ordenId) => _ordenes.getHistorial(ordenId);

  @override
  Future<List<RepuestoOrdenEntity>> getRepuestos(String ordenId) => _ordenes.getRepuestos(ordenId);

  @override
  Future<RepuestoOrdenEntity> crearRepuesto(RepuestoOrdenEntity repuesto) => _ordenes.createRepuesto(repuesto);

  @override
  Future<RepuestoOrdenEntity> actualizarRepuesto(RepuestoOrdenEntity repuesto) => _ordenes.updateRepuesto(repuesto);

  @override
  Future<void> eliminarRepuesto(String id) => _ordenes.deleteRepuesto(id);

  @override
  Future<List<RepuestoTallerEntity>> getCatalogo() => _catalogo.getAll();

  @override
  Future<List<TallerEntity>> getTalleres() => _talleres.getActivos();

  @override
  Future<List<MecanicoTallerEntity>> getMecanicos() => _ordenes.getMecanicos();
}
