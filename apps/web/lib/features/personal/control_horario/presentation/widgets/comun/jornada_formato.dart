import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:material_ui/material_ui.dart';

/// Formatos y colores comunes del control horario
abstract final class JornadaFormato {
  static const String vacio = '—';

  static const List<String> diasCortos = <String>['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const List<String> meses = <String>[
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  static String _dos(int n) => n.toString().padLeft(2, '0');

  /// "07:05"
  static String hora(DateTime? d) => d == null ? vacio : '${_dos(d.hour)}:${_dos(d.minute)}';

  /// "26/11/2026"
  static String fecha(DateTime d) => '${_dos(d.day)}/${_dos(d.month)}/${d.year}';

  /// "Mié 26/11"
  static String fechaCorta(DateTime d) => '${diasCortos[d.weekday - 1]} ${_dos(d.day)}/${_dos(d.month)}';

  /// "Diciembre 2026"
  static String mes(DateTime d) => '${meses[d.month - 1][0].toUpperCase()}${meses[d.month - 1].substring(1)} ${d.year}';

  /// "8h 05m" (sin decimales)
  static String duracion(Duration d) {
    if (d == Duration.zero) {
      return '0h';
    }
    final String signo = d.isNegative ? '−' : '';
    final int min = d.inMinutes.abs();
    final int m = min % 60;
    return m == 0 ? '$signo${min ~/ 60}h' : '$signo${min ~/ 60}h ${_dos(m)}m';
  }

  /// Diferencia con signo: "+15m", "−2h"
  static String diferencia(Duration d) => d > Duration.zero ? '+${duracion(d)}' : duracion(d);

  /// Horas enteras redondeadas para totales ("166 h")
  static String horas(Duration d) => '${(d.inMinutes / 60).round()} h';

  /// "M 07:00-15:00"
  static String turno(JornadaDia j) {
    if (j.turnos.isEmpty) {
      return vacio;
    }
    return '${hora(j.inicioPlan)}-${hora(j.finPlan)}';
  }

  static Color colorEstado(EstadoJornada e) {
    switch (e) {
      case EstadoJornada.completa:
        return AppColors.success;
      case EstadoJornada.enCurso:
        return AppColors.primary;
      case EstadoJornada.incompleta:
        return AppColors.warning;
      case EstadoJornada.sinFichaje:
        return AppColors.error;
      case EstadoJornada.ausencia:
        return AppColors.turnoMorado;
      case EstadoJornada.pendiente:
      case EstadoJornada.libre:
        return AppColors.gray400;
    }
  }

  static Color colorIncidencia(IncidenciaJornada i) {
    if (i.resuelta) {
      return AppColors.gray400;
    }
    return i.tipo.grave ? AppColors.error : AppColors.warning;
  }

  static Color colorDiferencia(Duration d) {
    if (d.inMinutes.abs() <= 30) {
      return AppColors.gray600;
    }
    return d.isNegative ? AppColors.error : AppColors.info;
  }
}
