import 'entities/importacion_personal_entity.dart';

/// Error de negocio de la importación de personal (mensaje legible)
class ImportacionPersonalException implements Exception {
  const ImportacionPersonalException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Importación de personal desde el listado del programa de nóminas
abstract class ImportacionPersonalDataSource {
  /// Fichas de la empresa (activas e inactivas) para detectar quién ya existe
  Future<List<PersonalExistenteEntity>> getExistentes();

  /// Lee el PDF o la foto del listado con IA (edge function `leer-listado-personal`)
  Future<LecturaListadoPersonalEntity> leerDocumento(DocumentoListadoPersonal documento);

  /// Graba las personas elegidas (RPC `fn_importar_personal`)
  Future<ResultadoImportacionPersonal> importar(List<PersonaImportarEntity> personas);
}
