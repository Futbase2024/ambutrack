import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Contrato para programar citas de taller/ITV (RPC `fn_jm_programar_cita`)
abstract class CitaMantenimientoRepository {
  /// Programa la cita (crea el mantenimiento o la ITV) y, si [avisarTrafico],
  /// avisa a los jefes de tráfico. Devuelve el ID de la cita creada.
  Future<String> programarCita({
    required String vehiculoId,
    required TipoCitaMantenimiento tipo,
    required DateTime inicio,
    required DateTime fin,
    String? tallerId,
    String? descripcion,
    bool avisarTrafico = true,
  });
}
