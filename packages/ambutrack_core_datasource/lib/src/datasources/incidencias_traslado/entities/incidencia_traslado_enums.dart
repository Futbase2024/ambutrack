/// Ciclo de vida de una incidencia de servicio
enum EstadoIncidenciaTraslado {
  /// Enviada por el conductor, sin respuesta de coordinación
  abierta('abierta', 'Abierta'),

  /// Coordinación ha respondido (p. ej. "espera 10 min") pero sigue abierta
  atendida('atendida', 'Atendida'),

  /// Cerrada (por coordinación o porque el conductor localizó al paciente)
  resuelta('resuelta', 'Resuelta');

  const EstadoIncidenciaTraslado(this.value, this.label);

  final String value;
  final String label;

  bool get pendiente => this != EstadoIncidenciaTraslado.resuelta;

  static EstadoIncidenciaTraslado fromValue(String? value) {
    return EstadoIncidenciaTraslado.values.firstWhere(
      (EstadoIncidenciaTraslado e) => e.value == value,
      orElse: () => EstadoIncidenciaTraslado.abierta,
    );
  }
}

/// Decisión tomada sobre una incidencia
enum ResolucionIncidenciaTraslado {
  esperar('esperar', 'Esperar', 'Que espere en el origen'),
  continuar('continuar', 'Continuar', 'Continuar el servicio'),
  reprogramado('reprogramado', 'Reprogramado', 'Reprogramar la hora'),
  desasignado('desasignado', 'Desasignado', 'Desasignar conductor'),
  anulado('anulado', 'Anulado', 'Anular el servicio'),
  noRealizado('no_realizado', 'No realizado', 'Marcar como no realizado'),
  localizadoPorConductor('localizado_por_conductor', 'Localizado por el conductor', 'Paciente localizado');

  const ResolucionIncidenciaTraslado(this.value, this.label, this.accion);

  /// Valor en BD / parámetro de la RPC
  final String value;

  /// Etiqueta corta (badges, historial)
  final String label;

  /// Texto de la opción en el diálogo de gestión
  final String accion;

  /// Opciones que puede elegir coordinación
  static const List<ResolucionIncidenciaTraslado> deCoordinacion = <ResolucionIncidenciaTraslado>[
    esperar,
    continuar,
    reprogramado,
    desasignado,
    anulado,
    noRealizado,
  ];

  /// Resoluciones que admiten aplicarse también a la vuelta
  bool get admiteVuelta =>
      this == ResolucionIncidenciaTraslado.desasignado ||
      this == ResolucionIncidenciaTraslado.anulado ||
      this == ResolucionIncidenciaTraslado.noRealizado;

  static ResolucionIncidenciaTraslado? fromValue(String? value) {
    if (value == null) return null;
    for (final ResolucionIncidenciaTraslado r in ResolucionIncidenciaTraslado.values) {
      if (r.value == value) return r;
    }
    return null;
  }
}
