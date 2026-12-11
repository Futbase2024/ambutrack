import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Encuesta de satisfacción del paciente que recoge la tripulación al finalizar el traslado
abstract class EncuestaSatisfaccionRepository {
  /// Encuesta ya registrada del traslado (null si no hay)
  Future<EncuestaSatisfaccionEntity?> getByTraslado(String trasladoId);

  /// Registra la valoración o el "no quiere responder"
  Future<EncuestaSatisfaccionEntity> registrar(NuevaEncuestaSatisfaccion encuesta);
}
