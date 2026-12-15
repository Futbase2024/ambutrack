import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';

/// Categorías de avería del formulario del conductor.
///
/// Cada una se guarda con uno de los tipos que admite `incidencias_vehiculos.tipo`.
enum CategoriaAveria {
  motor('Motor', Icons.engineering_outlined, TipoIncidencia.mecanica),
  neumaticos('Neumáticos', Icons.tire_repair_outlined, TipoIncidencia.neumaticos),
  lucesSirena('Luces / Sirena', Icons.emergency_outlined, TipoIncidencia.electrica),
  climatizacion('Climatización', Icons.ac_unit, TipoIncidencia.electrica),
  materialSanitario('Material sanitario', Icons.medical_services_outlined, TipoIncidencia.equipamiento),
  carroceria('Carrocería', Icons.directions_car_outlined, TipoIncidencia.carroceria),
  otro('Otro', Icons.more_horiz, TipoIncidencia.otra);

  const CategoriaAveria(this.etiqueta, this.icono, this.tipo);

  final String etiqueta;
  final IconData icono;
  final TipoIncidencia tipo;
}

/// Gravedad en 3 niveles. "No puede circular" la eleva a prioridad crítica.
enum GravedadAveria {
  leve('Leve', AppColors.success, PrioridadIncidencia.baja),
  moderada('Moderada', AppColors.warning, PrioridadIncidencia.media),
  grave('Grave', AppColors.emergency, PrioridadIncidencia.alta);

  const GravedadAveria(this.etiqueta, this.color, this.prioridad);

  final String etiqueta;
  final Color color;
  final PrioridadIncidencia prioridad;
}

/// Título que se guarda en la avería (el conductor no lo escribe)
String tituloAveria(CategoriaAveria categoria, GravedadAveria gravedad, {required bool noPuedeCircular}) {
  final String base = '${categoria.etiqueta} · ${gravedad.etiqueta}';
  return noPuedeCircular ? '$base · No puede circular' : base;
}
