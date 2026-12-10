import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/vehiculos/its/domain/repositories/its_repository.dart';
import 'package:flutter/foundation.dart';

/// Pass-through al datasource de ITS del core.
///
/// Se registra a mano en `initializeDependencies()` (sin anotación injectable).
class ItsRepositoryImpl implements ItsRepository {
  ItsRepositoryImpl() : _dataSource = VehiculoItsDataSourceFactory.createSupabase();

  final VehiculoItsDataSource _dataSource;

  Future<T> _log<T>(String operacion, Future<T> Function() accion) async {
    try {
      debugPrint('🚑 ItsRepository: $operacion');
      return await accion();
    } catch (e) {
      debugPrint('❌ ItsRepository.$operacion: $e');
      rethrow;
    }
  }

  @override
  Future<List<ItsEstadoVehiculoEntity>> getEstadoFlota() => _log('getEstadoFlota', _dataSource.getEstadoFlota);

  @override
  Future<ItsEstadoVehiculoEntity?> getEstadoVehiculo(String vehiculoId) =>
      _log('getEstadoVehiculo', () => _dataSource.getEstadoVehiculo(vehiculoId));

  @override
  Future<List<VehiculoItsEntity>> getByVehiculo(String vehiculoId) =>
      _log('getByVehiculo', () => _dataSource.getByVehiculo(vehiculoId));

  @override
  Future<VehiculoItsEntity> create(VehiculoItsEntity its) => _log('create', () => _dataSource.create(its));

  @override
  Future<VehiculoItsEntity> update(VehiculoItsEntity its) => _log('update', () => _dataSource.update(its));

  @override
  Future<void> delete(String id) => _log('delete', () => _dataSource.delete(id));

  @override
  Future<void> actualizarIntervalo({required String vehiculoId, required int meses}) =>
      _log('actualizarIntervalo', () => _dataSource.actualizarIntervalo(vehiculoId: vehiculoId, meses: meses));

  @override
  Future<String> subirDocumento({
    required String vehiculoId,
    required Uint8List bytes,
    required String nombreFichero,
  }) {
    return _log(
      'subirDocumento',
      () => _dataSource.subirDocumento(vehiculoId: vehiculoId, bytes: bytes, nombreFichero: nombreFichero),
    );
  }

  @override
  Future<String> urlDocumento(String path) => _log('urlDocumento', () => _dataSource.urlDocumento(path));

  @override
  Future<bool> estaBloqueado(String vehiculoId, {DateTime? fecha}) =>
      _log('estaBloqueado', () => _dataSource.estaBloqueado(vehiculoId, fecha: fecha));
}
