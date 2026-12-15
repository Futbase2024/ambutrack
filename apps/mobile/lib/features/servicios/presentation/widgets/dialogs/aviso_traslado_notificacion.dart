import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import 'traslado_aviso_dialogs.dart';
import 'traslado_resumen.dart';

/// Aviso de traslado asignado (verde) o desasignado (naranja) a partir de la
/// notificación, sin depender de que la pestaña Servicios esté montada.
///
/// Los datos salen de la metadata de la notificación: al desasignar, el conductor
/// ya no puede leer el traslado (RLS), así que no se consulta.
Future<void> mostrarAvisoTrasladoDeNotificacion(
  BuildContext context, {
  required NotificacionEntity notificacion,
}) {
  final TrasladoResumen resumen = TrasladoResumen.deNotificacion(notificacion);
  if (notificacion.tipo == NotificacionTipo.trasladoDesadjudicado) {
    return mostrarResumenDesasignadoDialog(context, resumen: resumen);
  }
  return mostrarResumenAsignadoDialog(context, resumen: resumen, esReasignacion: false);
}
