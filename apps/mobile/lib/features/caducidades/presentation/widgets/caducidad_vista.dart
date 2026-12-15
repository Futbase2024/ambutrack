import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';

/// Grupo de caducidad del rediseño: las 3 tarjetas resumen de la lista
enum GrupoCaducidad {
  caducado('Caducado', AppColors.emergency),
  proximo('En 30 días', AppColors.warning),
  ok('OK', AppColors.success);

  const GrupoCaducidad(this.etiqueta, this.color);

  final String etiqueta;
  final Color color;

  /// Fondo suave de la tarjeta resumen / cuenta atrás
  Color get fondo => switch (this) {
        GrupoCaducidad.caducado => AppColors.error.withValues(alpha: 0.1),
        GrupoCaducidad.proximo => AppColors.warning.withValues(alpha: 0.1),
        GrupoCaducidad.ok => AppColors.secondarySoft,
      };
}

/// Datos de presentación de la caducidad de un item (por días naturales)
class CaducidadVista {
  CaducidadVista(StockVehiculoEntity item, {DateTime? hoy})
      : fecha = item.fechaCaducidad,
        _hoy = DateUtils.dateOnly(hoy ?? DateTime.now());

  final DateTime? fecha;
  final DateTime _hoy;

  /// Días hasta la caducidad (negativo = caducado); null si no hay fecha
  int? get dias {
    final DateTime? f = fecha;
    return f == null ? null : DateUtils.dateOnly(f).difference(_hoy).inDays;
  }

  GrupoCaducidad get grupo {
    final int? d = dias;
    if (d == null || d > 30) return GrupoCaducidad.ok;
    return d < 0 ? GrupoCaducidad.caducado : GrupoCaducidad.proximo;
  }

  /// Color de la fecha en la tarjeta (OK en gris, el resto en su color)
  Color get colorFecha => grupo == GrupoCaducidad.ok ? AppColors.onSurfaceMuted : grupo.color;

  String get fechaTexto {
    final DateTime? f = fecha;
    if (f == null) return 'Sin fecha';
    return '${_dos(f.day)}/${_dos(f.month)}/${f.year}';
  }

  /// Badge de la lista: "Caducado", "Hoy", "12 días", "6 meses", "1 año"
  AppBadgeEstilo get badge {
    final int? d = dias;
    if (d == null) return AppBadgeEstilo.neutro('Sin fecha');
    return switch (grupo) {
      GrupoCaducidad.caducado => AppBadgeEstilo.error('Caducado'),
      GrupoCaducidad.proximo => AppBadgeEstilo.aviso(d == 0 ? 'Hoy' : _plural(d, 'día', 'días')),
      GrupoCaducidad.ok => AppBadgeEstilo.ok(_plazoLargo(d)),
    };
  }

  /// Cuenta atrás grande del detalle
  String get cuentaAtras {
    final int? d = dias;
    if (d == null) return 'Sin fecha de caducidad';
    if (d < 0) return 'Caducado hace ${_plural(-d, 'día', 'días')}';
    if (d == 0) return 'Caduca hoy';
    return 'Caduca en ${_plural(d, 'día', 'días')}';
  }

  static String _plazoLargo(int dias) {
    if (dias >= 365) return _plural(dias ~/ 365, 'año', 'años');
    return _plural(dias ~/ 30, 'mes', 'meses');
  }

  static String _plural(int n, String uno, String varios) => '$n ${n == 1 ? uno : varios}';

  static String _dos(int n) => n.toString().padLeft(2, '0');
}
