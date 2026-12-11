import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/informes/domain/repositories/satisfaccion_repository.dart';
import 'package:flutter/foundation.dart';

/// Pass-through al datasource de encuestas de satisfacción del core.
///
/// Se registra a mano en `initializeDependencies()` (sin anotación injectable).
class SatisfaccionRepositoryImpl implements SatisfaccionRepository {
  SatisfaccionRepositoryImpl() : _dataSource = EncuestasSatisfaccionDataSourceFactory.createSupabase();

  final EncuestasSatisfaccionDataSource _dataSource;

  @override
  Future<InformeSatisfaccionEntity> getInforme({required DateTime desde, required DateTime hasta}) {
    debugPrint('📊 SatisfaccionRepository: informe $desde → $hasta');
    return _dataSource.getInforme(desde: desde, hasta: hasta);
  }
}
