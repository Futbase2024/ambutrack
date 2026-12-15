import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_ausencia_chip.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/cuadrante_tabla_utils.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:material_ui/material_ui.dart';

/// Colores, textos y formatos compartidos por las vistas y el PDF del calendario
abstract final class CalendarioEstilo {
  static const List<String> meses = <String>[
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', //
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];

  static const List<String> diasSemana = <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  static const Color colorLibre = AppColors.gray300;
  static const Color colorFestivo = AppColors.error;

  /// Color principal del día: ausencia, tipo de turno o libre
  static Color color(DiaLaboral d) {
    final PeriodoIndisponibilidad? a = d.ausencia;
    if (a != null) {
      return cuadranteAusenciaColor(a);
    }
    if (d.turnos.isEmpty) {
      return colorLibre;
    }
    if (d.esGuardia) {
      return AppColors.turnoGuardia;
    }
    return TurnoVisual.de(d.turnos.first).color;
  }

  /// "Mañana", "12h Noche", "Baja Médica", "Vacaciones", "Libre"
  static String etiqueta(DiaLaboral d) {
    final PeriodoIndisponibilidad? a = d.ausencia;
    if (a != null) {
      return a.esVacaciones ? 'Vacaciones' : a.motivo;
    }
    if (d.turnos.isEmpty) {
      return 'Libre';
    }
    if (d.esGuardia) {
      return 'Guardia';
    }
    return d.turnos.map((TurnoEntity t) => TurnoVisual.de(t).etiqueta).toSet().join(' + ');
  }

  /// "07:00–15:00" (varios turnos separados por coma)
  static String horario(DiaLaboral d) => d.turnos.map(horarioTurno).join(', ');

  /// "06:00–14:00"
  static String horarioTurno(TurnoEntity t) => '${_hhmm(t.horaInicio)}–${_hhmm(t.horaFin)}';

  static String _hhmm(String hora) => hora.length >= 5 ? hora.substring(0, 5) : hora;

  /// "7h 30m", "152h", "0h"
  static String horas(Duration d) {
    final int minutos = d.inMinutes.abs();
    final int h = minutos ~/ 60;
    final int m = minutos % 60;
    final String signo = d.isNegative ? '−' : '';
    return m == 0 ? '$signo${h}h' : '$signo${h}h ${m.toString().padLeft(2, '0')}m';
  }

  /// Diferencia con signo: "+1h 15m", "−30m"
  static String diferencia(Duration d) => d.isNegative ? horas(d) : '+${horas(d)}';

  static Color colorDiferencia(Duration d) {
    if (d.inMinutes.abs() < 15) {
      return AppColors.gray600;
    }
    return d.isNegative ? AppColors.error : AppColors.success;
  }

  /// "Quedan 2 · 5 pendientes de aprobar (3 más del cupo)".
  /// "Quedan" descuenta solo lo aprobado; lo pendiente se indica aparte.
  static String textoSaldo(SaldoAusenciaEntity s) {
    final int quedan = s.diasTotales - s.diasAprobados < 0 ? 0 : s.diasTotales - s.diasAprobados;
    final StringBuffer t = StringBuffer('Quedan $quedan');
    if (s.diasPendientes > 0) {
      t.write(' · ${s.diasPendientes} pendiente${s.diasPendientes == 1 ? '' : 's'} de aprobar');
    }
    if (s.diasDisponibles < 0) {
      t.write(' (${-s.diasDisponibles} más del cupo)');
    }
    return t.toString();
  }

  /// Aviso de fichaje de un día pasado con turno: null si no aplica
  static EstadoFichajeDia? estadoFichaje(DiaLaboral d, DateTime hoy) {
    if (!d.fecha.isBefore(hoy) || (!d.conTurno && !d.conFichajes)) {
      return null;
    }
    if (d.pendientes.isNotEmpty) {
      return EstadoFichajeDia.incidencia;
    }
    return d.conFichajes ? EstadoFichajeDia.correcto : null;
  }
}

/// Resultado del fichaje de un día ya pasado
enum EstadoFichajeDia {
  correcto(Icons.check_circle, AppColors.success),
  incidencia(Icons.warning_amber_rounded, AppColors.warning);

  const EstadoFichajeDia(this.icono, this.color);

  final IconData icono;
  final Color color;
}
