import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Importación de personal desde el listado del programa de nóminas
abstract class ImportacionPersonalRepository {
  Future<List<PersonalExistenteEntity>> getExistentes();

  Future<LecturaListadoPersonalEntity> leerDocumento(DocumentoListadoPersonal documento);

  Future<ResultadoImportacionPersonal> importar(List<PersonaImportarEntity> personas);
}
