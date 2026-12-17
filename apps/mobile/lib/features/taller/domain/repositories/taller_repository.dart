import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Órdenes de reparación del taller (jefe de mantenimiento y mecánico)
abstract class TallerRepository {
  /// Todas las órdenes de la empresa (más recientes primero)
  Future<List<OrdenReparacionEntity>> getOrdenes();

  /// Orden por ID (null si no existe o no se puede ver)
  Future<OrdenReparacionEntity?> getOrden(String id);

  /// Órdenes de un vehículo
  Future<List<OrdenReparacionEntity>> getOrdenesDeVehiculo(String vehiculoId);

  /// Crea una orden. Si lleva avería, la BD la pasa a "En reparación" y la asigna
  Future<OrdenReparacionEntity> crearOrden(OrdenReparacionEntity orden);

  /// Guarda cambios (trabajos, horas, km, mecánico...)
  Future<OrdenReparacionEntity> actualizarOrden(OrdenReparacionEntity orden);

  /// Cambia el estado. La BD valida la transición y quién puede hacerla
  Future<OrdenReparacionEntity> cambiarEstado(String id, EstadoOrdenReparacion estado);

  /// Línea de tiempo de estados, más antiguo primero
  Future<List<CambioEstadoOrdenEntity>> getHistorial(String ordenId);

  /// Repuestos de una orden
  Future<List<RepuestoOrdenEntity>> getRepuestos(String ordenId);

  Future<RepuestoOrdenEntity> crearRepuesto(RepuestoOrdenEntity repuesto);

  /// Al pasar a "instalado" la BD descuenta el stock del catálogo
  Future<RepuestoOrdenEntity> actualizarRepuesto(RepuestoOrdenEntity repuesto);

  Future<void> eliminarRepuesto(String id);

  /// Catálogo de repuestos del taller (stock)
  Future<List<RepuestoTallerEntity>> getCatalogo();

  /// Talleres de la empresa
  Future<List<TallerEntity>> getTalleres();

  /// Mecánicos y jefes de mantenimiento a los que se puede asignar
  Future<List<MecanicoTallerEntity>> getMecanicos();
}
