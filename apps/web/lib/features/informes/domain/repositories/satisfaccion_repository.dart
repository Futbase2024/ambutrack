import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Informe de satisfacción del paciente (encuestas recogidas por la tripulación en el móvil)
abstract class SatisfaccionRepository {
  /// Agregados del periodo por fecha del servicio ([desde] y [hasta] incluidos)
  Future<InformeSatisfaccionEntity> getInforme({required DateTime desde, required DateTime hasta});
}
