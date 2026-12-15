import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Medidas fijas de la tabla semanal del cuadrante
abstract final class CuadranteTablaMedidas {
  /// Ancho de la columna de personal
  static const double anchoPersonal = 220;

  /// Ancho de la columna de resumen semanal
  static const double anchoSemana = 112;

  /// Altura fija de cada fila de personal
  static const double altoFila = 68;

  /// Jornada ordinaria de referencia (no hay horas de contrato en BD)
  static const Duration referenciaSemana = Duration(hours: 40);
}

/// Los 7 días de la semana que empieza en [lunes], siempre a las 00:00
/// (se usan como fecha de los turnos creados en la celda)
List<DateTime> diasDeSemana(DateTime lunes) {
  return List<DateTime>.generate(7, (int i) => DateTime(lunes.year, lunes.month, lunes.day + i));
}

/// Compara dos fechas ignorando la hora
bool mismaFecha(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Indica si [dia] es hoy
bool esHoy(DateTime dia) => mismaFecha(dia, DateTime.now());

/// Convierte "HH:mm" a minutos desde medianoche
int horaAMinutos(String hora) {
  final List<String> partes = hora.split(':');
  final int horas = int.tryParse(partes.first) ?? 0;
  final int minutos = partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0;
  return horas * 60 + minutos;
}

/// "07:00" → "07", "07:30" → "07:30" (formato compacto para la tarjeta)
String horaCorta(String hora) => hora.endsWith(':00') ? hora.substring(0, hora.length - 3) : hora;

/// Formato de horas: "8h", "37h 30m", "45m"
String formatearHoras(Duration d) {
  final int h = d.inHours;
  final int m = d.inMinutes.remainder(60);
  if (h == 0) {
    return '${m}m';
  }
  return m == 0 ? '${h}h' : '${h}h ${m.toString().padLeft(2, '0')}m';
}

/// Indica si el turno termina en un día distinto al que empieza
bool cruzaMedianoche(TurnoEntity turno) => !mismaFecha(turno.fechaInicio.toLocal(), turno.fechaFin.toLocal());

/// Horario visible del turno en [dia]: los turnos que cruzan medianoche
/// se parten (primer día hasta 00:00, segundo desde 00:00)
({String inicio, String fin}) horarioEnDia(TurnoEntity turno, DateTime dia) {
  if (!cruzaMedianoche(turno)) {
    return (inicio: turno.horaInicio, fin: turno.horaFin);
  }
  return mismaFecha(dia, turno.fechaInicio)
      ? (inicio: turno.horaInicio, fin: '00:00')
      : (inicio: '00:00', fin: turno.horaFin);
}

/// Matrícula del vehículo asignado o null si no hay / no se encuentra
String? matriculaDe(String? idVehiculo, List<VehiculoEntity> vehiculos) {
  if (idVehiculo == null || idVehiculo.isEmpty) {
    return null;
  }
  for (final VehiculoEntity v in vehiculos) {
    if (v.id == idVehiculo) {
      return v.matricula;
    }
  }
  return null;
}

/// Duración del turno que cae dentro de la semana [lunes, lunes + 7d)
Duration duracionEnSemana(TurnoEntity turno, DateTime lunes) {
  final DateTime desde = DateTime(lunes.year, lunes.month, lunes.day);
  final DateTime hasta = desde.add(const Duration(days: 7));
  final DateTime inicio = turno.inicioReal.isBefore(desde) ? desde : turno.inicioReal;
  final DateTime fin = turno.finReal.isAfter(hasta) ? hasta : turno.finReal;
  return fin.isAfter(inicio) ? fin.difference(inicio) : Duration.zero;
}

/// Aspecto visual (color, icono y etiqueta) de un turno según su tipo y duración.
/// En guardia (sábado, domingo o festivo) el color sale del horario real
/// (no del tipo guardado), con un color bien distinto por franja de guardia.
class TurnoVisual {
  const TurnoVisual({required this.color, required this.icono, required this.etiqueta});

  factory TurnoVisual.de(TurnoEntity turno, {bool guardia = false}) {
    if (guardia) {
      final _FranjaGuardia g = _FranjaGuardia.de(turno);
      return TurnoVisual(color: g.color, icono: g.icono, etiqueta: 'Guardia · ${g.etiqueta}');
    }
    final _Franja f = _Franja.de(turno);
    return TurnoVisual(color: f.color, icono: f.icono, etiqueta: f._etiqueta ?? turno.tipoTurno.nombre);
  }

  final Color color;
  final IconData icono;
  final String etiqueta;
}

/// Duración del turno en minutos (sumando 24h si cruza medianoche)
int _duracionMinutos(TurnoEntity turno, {required bool cruza}) {
  int fin = horaAMinutos(turno.horaFin);
  if (cruza) {
    fin += 24 * 60;
  }
  return fin - horaAMinutos(turno.horaInicio);
}

/// Franja visual de un turno entre semana: los tipos especiales (24h, 12h) van antes que el tipo base
enum _Franja {
  h24(AppColors.turnoMorado, Icons.emergency_outlined, '24 Horas'),
  noche12(AppColors.turnoAzul, Icons.dark_mode_outlined, '12h Noche'),
  dia12(AppColors.turnoTurquesa, Icons.light_mode_outlined, '12h Día'),
  manana(AppColors.success, Icons.wb_sunny_outlined, null),
  tarde(AppColors.turnoNaranja, Icons.wb_twilight, null),
  noche(AppColors.turnoAzul, Icons.nightlight_outlined, null),
  personalizado(AppColors.turnoGris, Icons.tune, null);

  const _Franja(this.color, this.icono, this._etiqueta);

  final Color color;
  final IconData icono;
  final String? _etiqueta;

  static _Franja de(TurnoEntity turno) {
    final bool cruza = cruzaMedianoche(turno);
    if (cruza && turno.horaInicio == turno.horaFin) {
      return h24;
    }
    final int duracion = _duracionMinutos(turno, cruza: cruza);
    if (duracion >= 690 && duracion <= 750) {
      return cruza ? noche12 : dia12;
    }
    switch (turno.tipoTurno) {
      case TipoTurno.manana:
        return manana;
      case TipoTurno.tarde:
        return tarde;
      case TipoTurno.noche:
        return noche;
      case TipoTurno.personalizado:
        return personalizado;
    }
  }
}

/// Franja de una guardia según su horario real:
/// 24h → noche (cruza medianoche o empieza desde las 20) → día largo (11,5h o más)
/// → mañana (empieza antes de las 12) → tarde
enum _FranjaGuardia {
  h24(AppColors.turnoGuardia24h, Icons.emergency_outlined, '24 Horas'),
  noche(AppColors.turnoGuardiaNoche, Icons.nightlight_outlined, 'Noche'),
  diaLargo(AppColors.turnoGuardiaDiaLargo, Icons.light_mode_outlined, 'Día completo'),
  manana(AppColors.turnoGuardiaManana, Icons.wb_sunny_outlined, 'Mañana'),
  tarde(AppColors.turnoGuardiaTarde, Icons.wb_twilight, 'Tarde');

  const _FranjaGuardia(this.color, this.icono, this.etiqueta);

  final Color color;
  final IconData icono;
  final String etiqueta;

  static _FranjaGuardia de(TurnoEntity turno) {
    final bool cruza = cruzaMedianoche(turno);
    if (cruza && turno.horaInicio == turno.horaFin) {
      return h24;
    }
    final int inicio = horaAMinutos(turno.horaInicio);
    if (cruza || inicio >= 20 * 60) {
      return noche;
    }
    if (_duracionMinutos(turno, cruza: cruza) >= 690) {
      return diaLargo;
    }
    return inicio < 12 * 60 ? manana : tarde;
  }
}

/// Sábados, domingos y festivos no hay mañana/tarde/noche: los turnos son guardias
/// ([festivos]: nombre del festivo por fecha a las 00:00)
bool esDiaDeGuardia(DateTime dia, Map<DateTime, String> festivos) =>
    dia.weekday == DateTime.saturday ||
    dia.weekday == DateTime.sunday ||
    festivos.containsKey(DateTime(dia.year, dia.month, dia.day));
