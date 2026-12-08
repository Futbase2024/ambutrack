import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/itv_revisiones_repository.dart';

/// Implementación pass-through del repositorio de ITV y revisiones.
class ItvRevisionesRepositoryImpl implements ItvRevisionesRepository {
  ItvRevisionesRepositoryImpl() : _dataSource = ItvRevisionDataSourceFactory.createSupabase();

  final ItvRevisionDataSource _dataSource;

  @override
  Future<List<ItvRevisionEntity>> getByVehiculo(String vehiculoId) async {
    debugPrint('📦 ItvRevisionesRepository: ITV/revisiones del vehículo $vehiculoId');
    return await _dataSource.getByVehiculo(vehiculoId);
  }
}
