/// Fichaje real del conductor para su turno del día
/// (`registros_horarios` + `inicios_turno` de la app móvil)
class FichajeTurno {
  const FichajeTurno({
    required this.entrada,
    this.salida,
    this.finTurno,
    this.estadoValidacion,
    this.idVehiculoReal,
    this.matriculaReal,
  });

  final DateTime entrada;
  final DateTime? salida;

  /// Cierre del turno desde la app (`inicios_turno.fin_turno_at`)
  final DateTime? finTurno;

  /// no_requiere | pendiente | aprobado | rechazado (null = sin inicio de turno)
  final String? estadoValidacion;

  /// Vehículo con el que ha salido de verdad
  final String? idVehiculoReal;
  final String? matriculaReal;

  /// Hora de cierre (salida fichada o fin de turno), la más temprana
  DateTime? get cierre {
    final DateTime? a = salida;
    final DateTime? b = finTurno;
    if (a == null) {
      return b;
    }
    if (b == null) {
      return a;
    }
    return a.isBefore(b) ? a : b;
  }
}

/// Situación real del conductor respecto a su turno
enum EstadoPresencia {
  enTurno,
  pendienteValidar,
  rechazado,
  sinFichar,
  retraso,
  noFicho,
  terminado;

  /// Orden en el panel: primero los que están trabajando
  int get prioridad => switch (this) {
    EstadoPresencia.enTurno => 0,
    EstadoPresencia.pendienteValidar => 1,
    EstadoPresencia.retraso => 2,
    EstadoPresencia.rechazado => 3,
    EstadoPresencia.sinFichar => 4,
    EstadoPresencia.noFicho => 5,
    EstadoPresencia.terminado => 6,
  };
}

/// Estado calculado + dato que acompaña a la etiqueta (hora o minutos)
class PresenciaTurno {
  const PresenciaTurno(this.estado, {this.hora, this.minutosRetraso});

  /// Calcula la presencia a partir del turno planificado y del fichaje
  factory PresenciaTurno.calcular({
    required DateTime? inicioTurno,
    required DateTime? finTurno,
    required FichajeTurno? fichaje,
    required DateTime ahora,
  }) {
    if (fichaje != null) {
      final DateTime? cierre = fichaje.cierre;
      if (cierre != null) {
        return PresenciaTurno(EstadoPresencia.terminado, hora: cierre);
      }
      return switch (fichaje.estadoValidacion) {
        'pendiente' => PresenciaTurno(EstadoPresencia.pendienteValidar, hora: fichaje.entrada),
        'rechazado' => PresenciaTurno(EstadoPresencia.rechazado, hora: fichaje.entrada),
        _ => PresenciaTurno(EstadoPresencia.enTurno, hora: fichaje.entrada),
      };
    }
    if (inicioTurno == null || !ahora.isAfter(inicioTurno.add(tolerancia))) {
      return PresenciaTurno(EstadoPresencia.sinFichar, hora: inicioTurno);
    }
    if (finTurno != null && ahora.isAfter(finTurno)) {
      return const PresenciaTurno(EstadoPresencia.noFicho);
    }
    return PresenciaTurno(EstadoPresencia.retraso, minutosRetraso: ahora.difference(inicioTurno).inMinutes);
  }

  /// Margen antes de considerar que el conductor llega tarde
  static const Duration tolerancia = Duration(minutes: 5);

  final EstadoPresencia estado;
  final DateTime? hora;
  final int? minutosRetraso;
}
