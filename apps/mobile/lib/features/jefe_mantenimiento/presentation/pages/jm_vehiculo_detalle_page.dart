import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../cubit/jm_vehiculo_detalle_cubit.dart';
import '../utils/jm_formato.dart';
import '../utils/jm_resumen_flota.dart';
import '../widgets/jm_comunes.dart';
import '../widgets/jm_ficha_secciones.dart';
import '../widgets/jm_lotes_vehiculo_sheet.dart';
import '../widgets/jm_tiles.dart';
import '../widgets/jm_vehiculo_ficha.dart';

/// Ficha de un vehículo: datos, vencimientos e incidencias
class JmVehiculoDetallePage extends StatelessWidget {
  const JmVehiculoDetallePage({super.key, required this.vehiculoId});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmVehiculoDetalleCubit>(
      create: (_) => getIt<JmVehiculoDetalleCubit>()..cargar(vehiculoId),
      child: BlocBuilder<JmVehiculoDetalleCubit, JmVehiculoDetalleState>(
        builder: (BuildContext context, JmVehiculoDetalleState state) {
          final VehiculoEntity? v = state.vehiculo;
          return Scaffold(
            backgroundColor: AppColors.surface,
            body: Column(
              children: <Widget>[
                AppCabecera(
                  titulo: v == null ? 'Vehículo' : etiquetaVehiculo(v),
                  acciones: <Widget>[
                    if (v != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: AppBadgeEstado(estilo: estiloEstadoVehiculo(v.estado)),
                      ),
                  ],
                ),
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: JmCargaView(
                      carga: state.carga,
                      error: state.error,
                      onReintentar: () => context.read<JmVehiculoDetalleCubit>().cargar(vehiculoId),
                      child: v == null ? const SizedBox.shrink() : _Contenido(vehiculo: v, state: state),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.vehiculo, required this.state});

  final VehiculoEntity vehiculo;
  final JmVehiculoDetalleState state;

  Future<void> _abrir(BuildContext context, String id) async {
    await context.push<void>('/jefe-mantenimiento/incidencias/$id');
    if (context.mounted) {
      await context.read<JmVehiculoDetalleCubit>().cargar(vehiculo.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String etiqueta = etiquetaVehiculo(vehiculo);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        JmVehiculoDatos(vehiculo: vehiculo, checklist: state.checklist),
        if (state.checklist != null) ...<Widget>[
          const SizedBox(height: 16),
          JmChecklistFallos(checklist: state.checklist!),
        ],
        const SizedBox(height: 16),
        JmDocumentacionSeccion(vehiculo: vehiculo, dotacion: state.dotacion),
        const SizedBox(height: 16),
        JmEquipamientoSeccion(
          dotacion: state.dotacion,
          onLinea: (StockVehiculoEntity linea) => mostrarLotesVehiculoSheet(
            context,
            linea,
            onCambio: () => context.read<JmVehiculoDetalleCubit>().cargar(vehiculo.id),
          ),
        ),
        const SizedBox(height: 16),
        JmHistorialMantenimientoSeccion(mantenimientos: state.mantenimientos),
        const SizedBox(height: 16),
        JmSeccion(
          titulo: 'Vencimientos y avisos',
          icono: Icons.notifications_active_outlined,
          color: AppColors.warning,
          child: state.alertas.isEmpty
              ? const JmVacio('Sin avisos abiertos.')
              : Column(
                  children: <Widget>[
                    for (final AlertaMantenimientoEntity a in state.alertas) JmVencimientoTile(alerta: a),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        JmSeccion(
          titulo: 'Incidencias',
          icono: Icons.report_problem_outlined,
          child: state.incidencias.isEmpty
              ? const JmVacio('Este vehículo no tiene incidencias.')
              : Column(
                  children: <Widget>[
                    for (final IncidenciaVehiculoEntity i in state.incidencias)
                      JmIncidenciaTile(
                        item: JmIncidenciaConVehiculo(incidencia: i, vehiculo: etiqueta),
                        mostrarEstado: true,
                        onTap: () => _abrir(context, i.id),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
