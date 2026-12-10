import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Agenda de mantenimientos/ITV y programación de citas
abstract class JmPlanificacionRepository {
  /// Citas entre [desde] y [hasta] (ambos incluidos)
  Future<List<CitaMantenimientoEntity>> getAgenda({required DateTime desde, required DateTime hasta});

  /// Programa una cita; si [avisarTrafico], avisa a los jefes de tráfico
  Future<String> programarCita({
    required String vehiculoId,
    required TipoCitaMantenimiento tipo,
    required DateTime inicio,
    required DateTime fin,
    String? tallerId,
    bool avisarTrafico = true,
  });

  /// Talleres activos de la empresa
  Future<List<TallerEntity>> getTalleres();
}
