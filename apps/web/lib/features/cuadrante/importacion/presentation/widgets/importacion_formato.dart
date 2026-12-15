import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/emparejador_personal.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Textos y colores comunes del asistente de importación
abstract final class ImportacionFormato {
  /// "Enero 2027"
  static String mes(int anio, int mes) {
    final String texto = DateFormat('MMMM yyyy', 'es_ES').format(DateTime(anio, mes));
    return '${texto[0].toUpperCase()}${texto.substring(1)}';
  }

  /// Letra del día de la semana (L M X J V S D)
  static String letraDia(int anio, int mes, int dia) =>
      const <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'][DateTime(anio, mes, dia).weekday - 1];

  static bool esFinDeSemana(int anio, int mes, int dia) => DateTime(anio, mes, dia).weekday >= DateTime.saturday;

  static String metodo(MetodoEmparejamiento m) => switch (m) {
    MetodoEmparejamiento.alias => 'Recordado',
    MetodoEmparejamiento.exacto => 'Exacto',
    MetodoEmparejamiento.aproximado => 'Aproximado',
    MetodoEmparejamiento.ambiguo => 'Dudoso',
    MetodoEmparejamiento.ninguno => 'Sin encontrar',
  };

  static Color colorMetodo(MetodoEmparejamiento m) => switch (m) {
    MetodoEmparejamiento.alias || MetodoEmparejamiento.exacto => AppColors.success,
    MetodoEmparejamiento.aproximado => AppColors.info,
    MetodoEmparejamiento.ambiguo => AppColors.warning,
    MetodoEmparejamiento.ninguno => AppColors.error,
  };

  /// (fondo, texto) de una celda de la vista previa
  static (Color, Color) colorCelda(CeldaTraducida celda) => switch (celda) {
    CeldaTurno() => (AppColors.primarySoft, AppColors.primary),
    CeldaAusencia(codigo: 'BJ') => (AppColors.errorSoft, AppColors.error),
    CeldaAusencia() => (AppColors.warningSoft, AppColors.warning),
    CeldaDesconocida() => (AppColors.error, Colors.white),
    CeldaLibre() => (Colors.transparent, AppColors.onSurfaceMuted),
  };

  /// Texto corto de la celda
  static String textoCelda(CeldaTraducida celda) => switch (celda) {
    CeldaTurno(:final String codigo) => codigo,
    CeldaAusencia(:final int anioImputacion) => '$anioImputacion',
    CeldaAusencia(:final String codigo) => codigo,
    CeldaDesconocida(:final String codigo) => codigo,
    CeldaLibre() => '',
  };
}
