import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

/// Antigüedad mínima (en años) para que un vehículo cuente en los promedios
const double kVehiculoAniosMinPromedio = 0.5;

/// Texto de los vehículos sin clasificación
const String kVehiculoSinClasificacion = 'Sin clasificar';

/// Fecha desde la que se cuenta el servicio: adquisición o, si no hay, 1 de enero del año de fabricación
DateTime vehiculoInicioServicio(VehiculoEntity v) => v.fechaAdquisicion ?? DateTime(v.anioFabricacion);

/// Años en servicio hasta [hoy] (con decimales); null si la fecha de inicio es futura
double? vehiculoAniosServicio(VehiculoEntity v, {DateTime? hoy}) {
  final int dias = (hoy ?? DateTime.now()).difference(vehiculoInicioServicio(v)).inDays;
  return dias <= 0 ? null : dias / 365.25;
}

/// Promedio de km por año en toda la vida del vehículo (km actuales ÷ años en servicio)
int? vehiculoKmAnual(VehiculoEntity v, {DateTime? hoy}) {
  final double? km = v.kmActual;
  final double? anios = vehiculoAniosServicio(v, hoy: hoy);
  if (km == null || anios == null) {
    return null;
  }
  return (km / anios).round();
}

/// Si el vehículo lleva suficiente tiempo en servicio para entrar en los promedios
bool vehiculoCuentaEnPromedio(VehiculoEntity v, {DateTime? hoy}) {
  final double? anios = vehiculoAniosServicio(v, hoy: hoy);
  return v.kmActual != null && anios != null && anios >= kVehiculoAniosMinPromedio;
}

/// Clasificación normalizada (A1, A2, C...) o "Sin clasificar"
String vehiculoClasificacionLabel(VehiculoEntity v) {
  final String c = v.clasificacion?.trim().toUpperCase() ?? '';
  return c.isEmpty ? kVehiculoSinClasificacion : c;
}

/// Columna "Km/año" de la rejilla de vehículos
GestionColumn<VehiculoEntity> vehiculoKmAnualColumn() => GestionColumn<VehiculoEntity>(
      label: 'Km/año',
      headerIcon: Icons.timeline,
      alignment: Alignment.centerRight,
      width: 120,
      sortValue: (VehiculoEntity v) => vehiculoKmAnual(v) ?? -1,
      cell: (VehiculoEntity v) => FlotaCellText(flotaKm(vehiculoKmAnual(v))),
      exportValue: vehiculoKmAnual,
      filterValue: (VehiculoEntity v) => vehiculoKmAnual(v) == null ? '' : flotaKm(vehiculoKmAnual(v)),
    );
