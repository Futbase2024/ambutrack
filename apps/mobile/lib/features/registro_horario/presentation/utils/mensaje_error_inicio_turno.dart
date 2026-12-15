/// Mensaje para el trabajador cuando falla iniciar turno.
///
/// El servidor rechaza iniciar turno en un día de ausencia o vacaciones aprobadas
/// con el error `AUSENCIA_APROBADA: motivo`.
String mensajeErrorInicioTurno(Object error) {
  final RegExpMatch? m = RegExp('AUSENCIA_APROBADA: ([^,"\\n)]+)').firstMatch('$error');
  if (m == null) {
    return 'Error al iniciar turno: $error';
  }
  return 'Hoy tienes "${m.group(1)!.trim()}" aprobado y no puedes iniciar turno. '
      'Si vas a trabajar, pide a coordinación que anule o modifique la ausencia.';
}
