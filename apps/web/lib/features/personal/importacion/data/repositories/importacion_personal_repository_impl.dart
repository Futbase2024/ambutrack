import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/repositories/importacion_personal_repository.dart';
import 'package:flutter/foundation.dart';

/// Pass-through al datasource de importación de personal del core.
///
/// Se registra a mano en `initializeDependencies()` (sin anotación injectable).
class ImportacionPersonalRepositoryImpl implements ImportacionPersonalRepository {
  ImportacionPersonalRepositoryImpl() : _dataSource = ImportacionPersonalDataSourceFactory.createSupabase();

  final ImportacionPersonalDataSource _dataSource;

  @override
  Future<List<PersonalExistenteEntity>> getExistentes() {
    debugPrint('📦 ImportacionPersonalRepository: fichas existentes');
    return _dataSource.getExistentes();
  }

  @override
  Future<LecturaListadoPersonalEntity> leerDocumento(DocumentoListadoPersonal documento) {
    debugPrint('📦 ImportacionPersonalRepository: leer ${documento.nombre ?? documento.mediaType}');
    return _dataSource.leerDocumento(documento);
  }

  @override
  Future<ResultadoImportacionPersonal> importar(List<PersonaImportarEntity> personas) {
    debugPrint('📦 ImportacionPersonalRepository: importar ${personas.length} personas');
    return _dataSource.importar(personas);
  }
}
