import 'entities/lectura_ficha_tecnica_entity.dart';

/// Error de negocio al leer una ficha técnica (mensaje legible)
class FichaTecnicaException implements Exception {
  const FichaTecnicaException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Lectura con IA de la tarjeta ITV (ficha técnica) de un vehículo
abstract class FichaTecnicaDataSource {
  /// Lee el PDF o la foto con la edge function `leer-ficha-tecnica`
  Future<LecturaFichaTecnicaEntity> leer(DocumentoFichaTecnica documento);
}
