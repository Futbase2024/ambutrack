import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/its_repository.dart';

/// Pass-through al datasource de ITS del core
class ItsRepositoryImpl implements ItsRepository {
  ItsRepositoryImpl() : _dataSource = VehiculoItsDataSourceFactory.createSupabase();

  final VehiculoItsDataSource _dataSource;

  @override
  Future<List<ItsEstadoVehiculoEntity>> getEstadoFlota() {
    debugPrint('📦 [ItsRepository] Cargando estado de la flota');
    return _dataSource.getEstadoFlota();
  }

  @override
  Future<ItsEstadoVehiculoEntity?> getEstadoVehiculo(String vehiculoId) => _dataSource.getEstadoVehiculo(vehiculoId);

  @override
  Future<List<VehiculoItsEntity>> getHistorial(String vehiculoId) => _dataSource.getByVehiculo(vehiculoId);

  @override
  Future<VehiculoItsEntity> create(VehiculoItsEntity its) {
    debugPrint('📦 [ItsRepository] Registrando ITS del vehículo ${its.vehiculoId}');
    return _dataSource.create(its);
  }

  @override
  Future<VehiculoItsEntity> update(VehiculoItsEntity its) {
    debugPrint('📦 [ItsRepository] Actualizando ITS ${its.id}');
    return _dataSource.update(its);
  }

  @override
  Future<void> actualizarIntervalo({required String vehiculoId, required int meses}) =>
      _dataSource.actualizarIntervalo(vehiculoId: vehiculoId, meses: meses);

  @override
  Future<String> subirDocumento({
    required String vehiculoId,
    required Uint8List bytes,
    required String nombreFichero,
  }) => _dataSource.subirDocumento(vehiculoId: vehiculoId, bytes: bytes, nombreFichero: nombreFichero);

  @override
  Future<String> urlDocumento(String path) => _dataSource.urlDocumento(path);
}
