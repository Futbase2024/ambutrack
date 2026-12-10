import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Incidencia reportada sin conexión que aún no ha llegado al servidor
class IncidenciaEnCola {
  const IncidenciaEnCola({required this.trasladoId, required this.mensaje, required this.fecha});

  final String trasladoId;
  final String mensaje;
  final DateTime fecha;
}

/// Incidencias de servicio del conductor (no localizado, rechaza el traslado...)
abstract class IncidenciasServicioRepository {
  /// Mensajes predefinidos (se guardan en memoria para poder reportar sin red)
  Future<List<MotivoIncidenciaTrasladoEntity>> getMotivos();

  /// Envía la incidencia a coordinación. Devuelve `true` si quedó guardada en
  /// el dispositivo por falta de conexión (se enviará sola).
  Future<bool> reportar({
    required String trasladoId,
    required MotivoIncidenciaTrasladoEntity motivo,
    String? nota,
    UbicacionEntity? ubicacion,
  });

  /// Cambia el mensaje y/o la nota de una incidencia sin resolver (requiere
  /// conexión). La versión anterior queda guardada y se avisa a coordinación.
  Future<void> actualizar({
    required String incidenciaId,
    required MotivoIncidenciaTrasladoEntity motivo,
    String? nota,
  });

  /// "Paciente localizado": el conductor cierra su incidencia
  Future<void> cerrarPorConductor(String incidenciaId);

  /// Incidencias sin resolver del conductor
  Future<List<IncidenciaTrasladoEntity>> getPendientes();

  /// Todas las incidencias de un traslado, resueltas incluidas (más recientes primero)
  Future<List<IncidenciaTrasladoEntity>> getByTraslado(String trasladoId);

  /// Incidencias reportadas en [desde, hasta) (RLS: solo las del conductor)
  Future<List<IncidenciaTrasladoEntity>> getByRangoFechas({required DateTime desde, required DateTime hasta});

  /// Incidencias sin resolver del conductor en tiempo real
  Stream<List<IncidenciaTrasladoEntity>> watchPendientes();

  /// Incidencia de [trasladoId] guardada sin conexión, si la hay
  IncidenciaEnCola? enColaPara(String trasladoId);
}
