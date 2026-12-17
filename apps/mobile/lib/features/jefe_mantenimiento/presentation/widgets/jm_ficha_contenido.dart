import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../its/presentation/widgets/its_ficha_seccion.dart';
import '../../../its/routes/its_routes.dart';
import '../cubit/jm_vehiculo_detalle_cubit.dart';
import '../utils/jm_formato.dart';
import '../utils/jm_resumen_flota.dart';
import 'jm_ficha_documentos.dart';
import 'jm_ficha_secciones.dart';
import 'jm_ficha_tecnica.dart';
import 'jm_tiles.dart';
import 'jm_vehiculo_ficha.dart';

/// Ficha del vehículo en una sola pantalla: primero las secciones de Stitch (datos, último checklist,
/// ITV y documentación, equipamiento, historial) y después el resto de información de la ficha
class JmFichaContenido extends StatelessWidget {
  const JmFichaContenido({super.key, required this.vehiculo, required this.state});

  final VehiculoEntity vehiculo;
  final JmVehiculoDetalleState state;

  @override
  Widget build(BuildContext context) {
    final List<Widget> secciones = <Widget>[
      JmVehiculoDatos(vehiculo: vehiculo),
      JmChecklistFallos(checklist: state.checklist),
      JmDocumentacionSeccion(vehiculo: vehiculo, dotacion: state.dotacion),
      JmEquipamientoSeccion(dotacion: state.dotacion),
      JmHistorialMantenimientoSeccion(mantenimientos: state.mantenimientos),
      _Incidencias(vehiculo: vehiculo, incidencias: state.incidencias),
      _Avisos(alertas: state.alertas),
      JmFichaTecnicaSeccion(ficha: vehiculo.fichaTecnica),
      JmIdentificacionSeccion(vehiculo: vehiculo),
      JmDocumentosSeccion(documentos: state.documentos),
      JmItvHistorialSeccion(revisiones: state.itv),
      ItsFichaSeccion(vehiculoId: vehiculo.id, rutaIts: rutaItsJefeMantenimiento),
    ];
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: secciones.length,
      separatorBuilder: (_, _) => const SizedBox(height: 20),
      itemBuilder: (_, int i) => secciones[i],
    );
  }
}

/// Vencimientos y avisos abiertos del vehículo
class _Avisos extends StatelessWidget {
  const _Avisos({required this.alertas});

  final List<AlertaMantenimientoEntity> alertas;

  @override
  Widget build(BuildContext context) {
    return JefaturaBloque(
      titulo: 'Vencimientos y avisos',
      child: alertas.isEmpty
          ? const JefaturaTodoEnOrden('Sin avisos abiertos.')
          : JefaturaListaTarjeta(
              filas: <Widget>[
                for (final AlertaMantenimientoEntity a in alertas)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    child: JmVencimientoTile(alerta: a),
                  ),
              ],
            ),
    );
  }
}

/// Incidencias del vehículo (abiertas y resueltas), con acceso a su detalle
class _Incidencias extends StatelessWidget {
  const _Incidencias({required this.vehiculo, required this.incidencias});

  final VehiculoEntity vehiculo;
  final List<IncidenciaVehiculoEntity> incidencias;

  Future<void> _abrir(BuildContext context, String id) async {
    await context.push<void>('/jefe-mantenimiento/incidencias/$id');
    if (context.mounted) {
      await context.read<JmVehiculoDetalleCubit>().cargar(vehiculo.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String etiqueta = etiquetaVehiculo(vehiculo);
    final int abiertas = incidencias.where(incidenciaAbierta).length;
    return JefaturaBloque(
      titulo: 'Incidencias',
      detalle: abiertas > 0 ? '$abiertas abiertas' : null,
      colorDetalle: AppColors.emergency,
      child: incidencias.isEmpty
          ? const JefaturaTodoEnOrden('Este vehículo no tiene incidencias.')
          : JefaturaListaTarjeta(
              filas: <Widget>[
                for (final IncidenciaVehiculoEntity i in incidencias)
                  JmIncidenciaTile(
                    item: JmIncidenciaConVehiculo(incidencia: i, vehiculo: etiqueta),
                    mostrarEstado: true,
                    onTap: () => _abrir(context, i.id),
                  ),
              ],
            ),
    );
  }
}
