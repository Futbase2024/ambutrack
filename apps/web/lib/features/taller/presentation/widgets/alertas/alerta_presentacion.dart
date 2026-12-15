import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Pantalla relacionada con cada tipo de alerta (para el botón "Abrir")
extension TipoAlertaMantenimientoNavegacion on TipoAlertaMantenimiento {
  /// Ruta GoRouter de la pantalla relacionada
  String get route {
    switch (this) {
      case TipoAlertaMantenimiento.itv:
        return '/flota/itv-revisiones';
      case TipoAlertaMantenimiento.seguro:
      case TipoAlertaMantenimiento.homologacion:
        return '/flota/documentacion';
      case TipoAlertaMantenimiento.mantenimientoVehiculo:
      case TipoAlertaMantenimiento.mantenimientoProgramado:
        return '/flota/mantenimiento-preventivo';
      case TipoAlertaMantenimiento.ordenAbierta:
        return '/taller/ordenes-reparacion';
      case TipoAlertaMantenimiento.repuestoPendiente:
        return '/taller/control-repuestos';
    }
  }

  /// Nombre visible de la pantalla relacionada
  String get pantalla {
    switch (this) {
      case TipoAlertaMantenimiento.itv:
        return 'ITV y revisiones';
      case TipoAlertaMantenimiento.seguro:
      case TipoAlertaMantenimiento.homologacion:
        return 'Documentación';
      case TipoAlertaMantenimiento.mantenimientoVehiculo:
      case TipoAlertaMantenimiento.mantenimientoProgramado:
        return 'Mantenimiento preventivo';
      case TipoAlertaMantenimiento.ordenAbierta:
        return 'Órdenes de reparación';
      case TipoAlertaMantenimiento.repuestoPendiente:
        return 'Control de repuestos';
    }
  }
}

/// Color de la severidad: rojo / naranja / azul
Color severidadAlertaColor(SeveridadAlertaMantenimiento s) {
  switch (s) {
    case SeveridadAlertaMantenimiento.critica:
      return AppColors.error;
    case SeveridadAlertaMantenimiento.aviso:
      return AppColors.warning;
    case SeveridadAlertaMantenimiento.info:
      return AppColors.info;
  }
}

/// Color del estado de gestión
Color estadoAlertaColor(EstadoAlertaMantenimiento e) {
  switch (e) {
    case EstadoAlertaMantenimiento.activa:
      return AppColors.primary;
    case EstadoAlertaMantenimiento.vista:
      return AppColors.gray500;
    case EstadoAlertaMantenimiento.pospuesta:
      return AppColors.secondaryDark;
    case EstadoAlertaMantenimiento.resuelta:
      return AppColors.success;
  }
}

/// Criterio de severidad mostrado en la ficha (mismas reglas que la BD)
String criterioAlerta(AlertaMantenimientoEntity a) => a.esPlazo
    ? 'Crítica si está vencida, aviso si vence en 7 días o menos, informativa si vence en 30 días o menos.'
    : 'Aviso a partir de 7 días, crítica a partir de 21 días.';
