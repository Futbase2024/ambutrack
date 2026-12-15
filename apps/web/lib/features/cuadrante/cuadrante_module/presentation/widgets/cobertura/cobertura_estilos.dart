import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:material_ui/material_ui.dart';

/// Colores y textos comunes de las vistas de cobertura
abstract final class CoberturaEstilos {
  /// Color principal de un nivel
  static Color color(NivelCobertura n) {
    switch (n) {
      case NivelCobertura.sinNecesidad:
        return AppColors.gray300;
      case NivelCobertura.sinPlanificar:
        return AppColors.gray400;
      case NivelCobertura.critico:
        return AppColors.error;
      case NivelCobertura.bajo:
        return AppColors.warning;
      case NivelCobertura.cubierto:
        return AppColors.success;
      case NivelCobertura.exceso:
        return AppColors.info;
    }
  }

  /// Fondo suave de un nivel (para celdas grandes)
  static Color fondo(NivelCobertura n) {
    switch (n) {
      case NivelCobertura.sinNecesidad:
        return AppColors.gray50;
      case NivelCobertura.sinPlanificar:
        return Colors.white;
      case NivelCobertura.critico:
      case NivelCobertura.bajo:
      case NivelCobertura.cubierto:
      case NivelCobertura.exceso:
        return color(n).withValues(alpha: 0.10);
    }
  }

  /// Color del texto sobre el fondo suave
  static Color texto(NivelCobertura n) {
    switch (n) {
      case NivelCobertura.sinNecesidad:
      case NivelCobertura.sinPlanificar:
        return AppColors.gray500;
      case NivelCobertura.critico:
        return AppColors.badgeErrorText;
      case NivelCobertura.bajo:
        return AppColors.badgeMantenimientoText;
      case NivelCobertura.cubierto:
        return AppColors.badgeDisponibleText;
      case NivelCobertura.exceso:
        return AppColors.badgeServicioText;
    }
  }

  static IconData? icono(NivelCobertura n) {
    switch (n) {
      case NivelCobertura.critico:
      case NivelCobertura.bajo:
        return Icons.warning_amber_rounded;
      case NivelCobertura.cubierto:
        return Icons.check_circle;
      case NivelCobertura.exceso:
        return Icons.arrow_upward;
      case NivelCobertura.sinNecesidad:
      case NivelCobertura.sinPlanificar:
        return null;
    }
  }

  /// Letra corta de la franja (M/T/N/P)
  static String letraFranja(TipoTurno t) {
    switch (t) {
      case TipoTurno.manana:
        return 'M';
      case TipoTurno.tarde:
        return 'T';
      case TipoTurno.noche:
        return 'N';
      case TipoTurno.personalizado:
        return 'P';
    }
  }

  static IconData iconoFranja(TipoTurno t) {
    switch (t) {
      case TipoTurno.manana:
        return Icons.wb_sunny_outlined;
      case TipoTurno.tarde:
        return Icons.wb_twilight;
      case TipoTurno.noche:
        return Icons.nightlight_outlined;
      case TipoTurno.personalizado:
        return Icons.schedule;
    }
  }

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

  /// "Martes 2 dic"
  static String fechaLarga(DateTime d) {
    const List<String> dias = <String>['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
    return '${dias[d.weekday - 1]} ${d.day} ${meses[d.month - 1].substring(0, 3)}';
  }

  /// Horas sin decimales ("38 h")
  static String horas(double h) => '${h.round()} h';
}
