import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/vehiculos/ficha_tecnica/domain/repositories/ficha_tecnica_repository.dart';
import 'package:flutter/foundation.dart';

/// Pass-through al datasource de lectura de fichas técnicas del core.
///
/// Se registra a mano en `initializeDependencies()` (sin anotación injectable).
class FichaTecnicaRepositoryImpl implements FichaTecnicaRepository {
  FichaTecnicaRepositoryImpl() : _dataSource = FichaTecnicaDataSourceFactory.createSupabase();

  final FichaTecnicaDataSource _dataSource;

  @override
  Future<LecturaFichaTecnicaEntity> leer(DocumentoFichaTecnica documento) {
    debugPrint('📦 FichaTecnicaRepository: leer ${documento.nombre ?? documento.mediaType}');
    return _dataSource.leer(documento);
  }
}
