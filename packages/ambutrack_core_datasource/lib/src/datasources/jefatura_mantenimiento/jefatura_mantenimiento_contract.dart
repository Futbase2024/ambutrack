import 'entities/cambio_estado_incidencia_entity.dart';
import 'entities/cita_mantenimiento_entity.dart';
import 'entities/movimiento_almacen_entity.dart';

/// Datos y acciones del modo Jefe de Mantenimiento (app móvil).
///
/// Las RPC `fn_jm_*` exigen rol admin/jefe_mantenimiento y limitan a la empresa del usuario.
abstract class JefaturaMantenimientoDataSource {
  /// Mantenimientos programados/en curso e ITV pendientes entre [desde] y [hasta] (ambos incluidos)
  Future<List<CitaMantenimientoEntity>> getAgenda({required DateTime desde, required DateTime hasta});

  /// Programa una cita y, si [avisarTrafico], notifica a los jefes de tráfico.
  /// Devuelve el ID de la cita creada.
  Future<String> programarCita({
    required String vehiculoId,
    required TipoCitaMantenimiento tipo,
    required DateTime inicio,
    required DateTime fin,
    String? tallerId,
    String? lugar,
    String? descripcion,
    bool avisarTrafico = true,
  });

  /// Línea de tiempo de estados de una incidencia (más antiguo primero)
  Future<List<CambioEstadoIncidenciaEntity>> getHistorialIncidencia(String incidenciaId);

  /// Últimos movimientos que entran o salen de los almacenes (más recientes primero)
  Future<List<MovimientoAlmacenEntity>> getMovimientosAlmacen({int limite = 20});
}
