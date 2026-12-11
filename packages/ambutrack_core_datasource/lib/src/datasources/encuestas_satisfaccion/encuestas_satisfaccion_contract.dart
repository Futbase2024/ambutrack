import 'entities/encuesta_satisfaccion_entity.dart';
import 'entities/informe_satisfaccion_entity.dart';

/// Error de negocio de las encuestas (mensaje legible de la RPC)
class EncuestaSatisfaccionException implements Exception {
  const EncuestaSatisfaccionException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Encuestas de satisfacción del paciente (tabla `encuestas_satisfaccion` y RPC `fn_*`)
abstract class EncuestasSatisfaccionDataSource {
  /// Encuesta registrada para un traslado (null si todavía no hay)
  Future<EncuestaSatisfaccionEntity?> getByTraslado(String trasladoId);

  /// Registra la encuesta (o "no quiere responder") de un traslado finalizado
  Future<EncuestaSatisfaccionEntity> registrar(NuevaEncuestaSatisfaccion encuesta);

  /// Informe agregado del periodo (fecha del servicio entre [desde] y [hasta], ambos incluidos)
  Future<InformeSatisfaccionEntity> getInforme({required DateTime desde, required DateTime hasta});
}
