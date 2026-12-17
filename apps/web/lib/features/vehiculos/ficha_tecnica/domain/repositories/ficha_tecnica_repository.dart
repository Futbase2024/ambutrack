import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Lectura con IA de la tarjeta ITV (ficha técnica) de un vehículo
abstract class FichaTecnicaRepository {
  Future<LecturaFichaTecnicaEntity> leer(DocumentoFichaTecnica documento);
}
