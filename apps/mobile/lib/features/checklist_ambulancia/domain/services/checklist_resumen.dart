import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Reglas de la lista de checklists del vehículo
///
/// - "Checklist de hoy" = el Pre-Servicio diario: pendiente hasta que exista
///   uno de ese vehículo con fecha (local) de hoy.
/// - % OK = presentes sobre presentes + ausentes (los "no aplica" no cuentan).
class ChecklistResumen {
  const ChecklistResumen._();

  static const TipoChecklist tipoDiario = TipoChecklist.preServicio;

  static const List<String> _meses = <String>[
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic', //
  ];

  /// El Pre-Servicio más reciente hecho hoy, o null si sigue pendiente.
  static ChecklistVehiculoEntity? deHoy(List<ChecklistVehiculoEntity> checklists, DateTime ahora) {
    ChecklistVehiculoEntity? ultimo;
    for (final ChecklistVehiculoEntity c in checklists) {
      if (c.tipo != tipoDiario || !_mismoDia(c.fechaRealizacion.toLocal(), ahora)) continue;
      if (ultimo == null || c.fechaRealizacion.isAfter(ultimo.fechaRealizacion)) ultimo = c;
    }
    return ultimo;
  }

  /// Porcentaje entero de elementos presentes (100 si no hay nada verificado).
  static int porcentajeOk(ChecklistVehiculoEntity c) {
    final int total = c.itemsPresentes + c.itemsAusentes;
    if (total == 0) return 100;
    return (c.itemsPresentes * 100 / total).floor();
  }

  /// true si no falta ningún elemento.
  static bool esCorrecto(ChecklistVehiculoEntity c) => c.itemsAusentes == 0;

  /// "7 dic 2026 · 07:08"
  static String fechaHora(DateTime fecha) {
    final DateTime f = fecha.toLocal();
    return '${f.day} ${_meses[f.month - 1]} ${f.year} · ${hora(f)}';
  }

  /// "07:08"
  static String hora(DateTime fecha) {
    final DateTime f = fecha.toLocal();
    return '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';
  }

  static bool _mismoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}
