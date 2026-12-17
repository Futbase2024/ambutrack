import 'package:ambutrack_web/features/trafico_diario/presentation/models/conductor_con_vehiculo.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/presencia_turno.dart';

export 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/presencia_turno.dart';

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
    this.capacidadPasajeros,
    this.tieneSillaElectrica,
    this.fichaje,
    this.fichajesCargados = false,
  });

  /// Fichaje real del día (null = no ha fichado)
  final FichajeTurno? fichaje;

  /// Se pudieron consultar los fichajes (si no, no se muestra la presencia)
  final bool fichajesCargados;

  /// Situación real del conductor a la hora [ahora]
  PresenciaTurno presencia(DateTime ahora) =>
      PresenciaTurno.calcular(inicioTurno: inicio, finTurno: fin, fichaje: fichaje, ahora: ahora);

  /// Ha salido con un vehículo distinto al planificado
  bool get vehiculoCambiado {
    final String? real = fichaje?.idVehiculoReal;
    return real != null && real != idVehiculo;
  }

  RecursoTurno conFichaje(FichajeTurno? f) => RecursoTurno(
    idConductor: idConductor,
    nombreConductor: nombreConductor,
    idVehiculo: idVehiculo,
    matricula: matricula,
    inicio: inicio,
    fin: fin,
    capacidadCamilla: capacidadCamilla,
    capacidadPasajeros: capacidadPasajeros,
    tieneSillaElectrica: tieneSillaElectrica,
    fichaje: f,
    fichajesCargados: true,
  );

  final String idConductor;
  final String nombreConductor;
  final String idVehiculo;
  final String matricula;

  /// Inicio y fin del turno
  final DateTime? inicio;
  final DateTime? fin;

  /// Plazas de camilla del vehículo (null = desconocido)
  final int? capacidadCamilla;

  /// Asientos para pacientes y acompañantes (`tvehiculos.capacidad_pasajeros`)
  final int? capacidadPasajeros;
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
