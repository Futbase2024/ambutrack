import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/lang/app_strings.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/export/gestion_report.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

// Utilidades de la rejilla de vehículos: estado, vencimientos, celdas, búsqueda y resumen.
/// Color neutro para el indicador de tipo de vehículo
const Color vehiculoTipoColor = AppColors.info;

/// Texto del estado del vehículo
String vehiculoEstadoLabel(VehiculoEstado estado) {
  switch (estado) {
    case VehiculoEstado.activo:
      return AppStrings.vehiculosEstadoDisponible;
    case VehiculoEstado.mantenimiento:
      return AppStrings.vehiculosEstadoMantenimiento;
    case VehiculoEstado.reparacion:
      return AppStrings.vehiculosEstadoReparacion;
    case VehiculoEstado.baja:
      return AppStrings.vehiculosEstadoBaja;
  }
}

/// Color del estado del vehículo
Color vehiculoEstadoColor(VehiculoEstado estado) {
  switch (estado) {
    case VehiculoEstado.activo:
      return AppColors.success;
    case VehiculoEstado.mantenimiento:
      return AppColors.warning;
    case VehiculoEstado.reparacion:
      return AppColors.highPriority;
    case VehiculoEstado.baja:
      return AppColors.error;
  }
}

/// Indicador de estado del vehículo
class VehiculoEstadoDot extends StatelessWidget {
  const VehiculoEstadoDot({required this.estado, super.key});

  final VehiculoEstado estado;

  @override
  Widget build(BuildContext context) {
    return GestionDotLabel(label: vehiculoEstadoLabel(estado), color: vehiculoEstadoColor(estado));
  }
}

/// Rojo si [fecha] ya ha vencido, naranja si vence en 30 días o menos, null si no
Color? vehiculoVencimientoColor(DateTime? fecha) {
  if (fecha == null) {
    return null;
  }
  final DateTime ahora = DateTime.now();
  if (fecha.isBefore(ahora)) {
    return AppColors.error;
  }
  return fecha.difference(ahora).inDays <= 30 ? AppColors.warning : null;
}

/// Celda exportable de una fecha de vencimiento (mismo color que en la rejilla)
GestionCell vehiculoVencimientoCell(DateTime? fecha) {
  final Color? color = vehiculoVencimientoColor(fecha);
  return GestionCell(fecha, color: color, bold: color != null);
}

/// Fecha que se pinta en rojo si ya ha vencido y en naranja si vence en 30 días
class VehiculoFechaVencimiento extends StatelessWidget {
  const VehiculoFechaVencimiento({required this.fecha, super.key});

  final DateTime? fecha;

  @override
  Widget build(BuildContext context) {
    final DateTime? f = fecha;
    if (f == null) {
      return const FlotaCellText(GestionFormatters.vacio);
    }
    final Color? color = vehiculoVencimientoColor(f);
    return FlotaCellText(GestionFormatters.fecha(f), color: color, bold: color != null);
  }
}

/// Celda ✓ / — para características booleanas del vehículo
class VehiculoFlagCell extends StatelessWidget {
  const VehiculoFlagCell({required this.value, super.key});

  final bool value;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: value
          ? const Icon(Icons.check_circle, size: 18, color: AppColors.success)
          : const FlotaCellText(GestionFormatters.vacio),
    );
  }
}

/// Situación de la próxima ITV para el filtro de columna
String vehiculoItvSituacion(DateTime fecha) {
  final Color? color = vehiculoVencimientoColor(fecha);
  if (color == null) {
    return 'Vigente';
  }
  return color == AppColors.error ? 'Vencida' : 'Vence en 30 días';
}

/// Situación de la caducidad (fin de vida útil) para el filtro de columna
String vehiculoCaducidadSituacion(DateTime? fecha) {
  if (fecha == null) {
    return 'Sin fecha';
  }
  final Color? color = vehiculoVencimientoColor(fecha);
  if (color == null) {
    return 'Vigente';
  }
  return color == AppColors.error ? 'Caducado' : 'Caduca en 30 días';
}


/// Filtra vehículos por texto (matrícula, marca, modelo, nº interno, alias)
List<VehiculoEntity> filtrarVehiculos(List<VehiculoEntity> vehiculos, {required String query}) {
  final String q = query.trim().toLowerCase();
  if (q.isEmpty) {
    return vehiculos;
  }
  return vehiculos
      .where(
        (VehiculoEntity v) =>
            v.matricula.toLowerCase().contains(q) ||
            v.marca.toLowerCase().contains(q) ||
            v.modelo.toLowerCase().contains(q) ||
            (v.numeroInterno?.toLowerCase().contains(q) ?? false) ||
            (v.alias?.toLowerCase().contains(q) ?? false),
      )
      .toList();
}

/// Resumen para la barra de estado
List<String> resumenVehiculos(List<VehiculoEntity> todos, int filtrados) {
  int count(VehiculoEstado e) => todos.where((VehiculoEntity v) => v.estado == e).length;
  return <String>[
    flotaResumenRegistros(todos.length, filtrados),
    'Disponibles ${count(VehiculoEstado.activo)}',
    'Mantenimiento ${count(VehiculoEstado.mantenimiento)}',
    'Reparación ${count(VehiculoEstado.reparacion)}',
    'Baja ${count(VehiculoEstado.baja)}',
  ];
}
