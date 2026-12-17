import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/cima_repository.dart';
import 'package:flutter/foundation.dart';

/// Pass-through al datasource de CIMA del core.
///
/// Se registra a mano en `initializeDependencies()` (sin anotación injectable).
class CimaRepositoryImpl implements CimaRepository {
  CimaRepositoryImpl() : _dataSource = CimaDataSourceFactory.createSupabase();

  final CimaDataSource _dataSource;

  @override
  Future<List<PresentacionCimaEntity>> buscarPorCn(String codigoNacional) {
    debugPrint('💊 CimaRepository: CN $codigoNacional');
    return _dataSource.buscarPorCn(codigoNacional);
  }

  @override
  Future<List<PresentacionCimaEntity>> buscarPorNombre(String nombre) {
    debugPrint('💊 CimaRepository: nombre "$nombre"');
    return _dataSource.buscarPorNombre(nombre);
  }
}
