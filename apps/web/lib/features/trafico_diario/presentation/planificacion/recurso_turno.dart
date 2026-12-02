import 'package:ambutrack_web/features/trafico_diario/presentation/models/conductor_con_vehiculo.dart';

/// Conductor con turno el día planificado, con su vehículo y lo que admite
class RecursoTurno {
  const RecursoTurno({
    required this.idConductor,
    required this.nombreConductor,
    required this.idVehiculo,
    required this.matricula,
    this.inicio,
    this.fin,
    this.capacidadCamilla,
    this.tieneSillaElectrica,
  });

  final String idConductor;
  final String nombreConductor;
  final String idVehiculo;
  final String matricula;

  /// Inicio y fin del turno
  final DateTime? inicio;
  final DateTime? fin;

  /// Plazas de camilla del vehículo (null = desconocido)
  final int? capacidadCamilla;
  final bool? tieneSillaElectrica;

  /// El vehículo no puede llevar camilla (solo si se sabe con certeza)
  bool get sinCamilla => capacidadCamilla != null && capacidadCamilla! <= 0;

  ConductorConVehiculo get conductorConVehiculo => ConductorConVehiculo(
    idConductor: idConductor,
    nombreConductor: nombreConductor,
    idVehiculo: idVehiculo,
    matriculaVehiculo: matricula,
  );

  /// La hora cae dentro del turno (sin datos de turno, se da por buena)
  bool cubre(DateTime hora) {
    final DateTime? a = inicio;
    final DateTime? b = fin;
    if (a == null || b == null) {
      return true;
    }
    return !hora.isBefore(a) && !hora.isAfter(b);
  }
}
