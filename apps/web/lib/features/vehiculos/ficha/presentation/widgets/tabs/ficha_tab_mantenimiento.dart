import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/orden_reparacion_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/orden_reparacion_state.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_dialogs.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_ui_helpers.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Pestaña "Mantenimiento": órdenes de taller y mantenimientos registrados
class FichaTabMantenimiento extends StatelessWidget {
  const FichaTabMantenimiento({required this.vehiculoId, required this.mantenimientos, super.key});

  final String vehiculoId;
  final List<MantenimientoEntity> mantenimientos;

  @override
  Widget build(BuildContext context) {
    final List<MantenimientoEntity> lista = List<MantenimientoEntity>.of(mantenimientos)
      ..sort((MantenimientoEntity a, MantenimientoEntity b) => b.fecha.compareTo(a.fecha));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _OrdenesTaller(vehiculoId: vehiculoId),
        const SizedBox(height: 24),
        FichaSeccion(
          title: 'Mantenimientos',
          subtitle: 'Preventivos y revisiones registrados',
          children: <Widget>[
            if (lista.isEmpty)
              const FichaVacio('Este vehículo no tiene mantenimientos registrados')
            else
              for (final MantenimientoEntity m in lista)
                FichaFila(
                  leading: fichaFecha(m.fecha),
                  title: '${m.tipoMantenimiento.displayName} · ${m.descripcion}',
                  subtitle: <String>[
                    flotaKm(m.kmVehiculo),
                    if (m.taller != null && m.taller!.trim().isNotEmpty) m.taller!.trim(),
                  ].join(' · '),
                  estado: FichaEstadoPill(text: m.estado.displayName, color: _estadoColor(m.estado)),
                  trailing: GestionFormatters.moneda(m.costoTotal),
                ),
          ],
        ),
      ],
    );
  }

  static Color _estadoColor(EstadoMantenimiento e) {
    switch (e) {
      case EstadoMantenimiento.programado:
        return AppColors.info;
      case EstadoMantenimiento.enProceso:
        return AppColors.warning;
      case EstadoMantenimiento.completado:
        return AppColors.success;
      case EstadoMantenimiento.cancelado:
        return AppColors.inactive;
    }
  }
}

class _OrdenesTaller extends StatelessWidget {
  const _OrdenesTaller({required this.vehiculoId});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OrdenReparacionBloc, OrdenReparacionState>(
      builder: (BuildContext context, OrdenReparacionState state) {
        final List<OrdenReparacionEntity> ordenes = state is OrdenReparacionLoaded
            ? (state.ordenes.where((OrdenReparacionEntity o) => o.vehiculoId == vehiculoId).toList()
              ..sort((OrdenReparacionEntity a, OrdenReparacionEntity b) => b.fechaEntrada.compareTo(a.fechaEntrada)))
            : <OrdenReparacionEntity>[];
        final double importe = ordenes
            .where((OrdenReparacionEntity o) => o.estado != EstadoOrdenReparacion.anulada)
            .fold<double>(0, (double s, OrdenReparacionEntity o) => s + o.costoTotal);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FichaKpiRow(
              kpis: <FichaKpi>[
                FichaKpi(
                  label: 'Órdenes abiertas',
                  value: '${ordenes.where((OrdenReparacionEntity o) => o.estado.isActiva).length}',
                  color: AppColors.warning,
                ),
                FichaKpi(label: 'Total histórico', value: '${ordenes.length}'),
                FichaKpi(label: 'Importe taller', value: GestionFormatters.moneda(importe)),
              ],
            ),
            FichaSeccion(
              title: 'Órdenes de taller',
              subtitle: 'Pulsa una orden para ver su detalle',
              children: <Widget>[
                if (state is OrdenReparacionError)
                  FichaVacio(state.message)
                else if (state is! OrdenReparacionLoaded)
                  const FichaCargando()
                else if (ordenes.isEmpty)
                  const FichaVacio('Este vehículo no tiene órdenes de reparación')
                else
                  for (final OrdenReparacionEntity o in ordenes)
                    FichaFila(
                      leading: o.numeroOrden.isEmpty ? GestionFormatters.vacio : o.numeroOrden,
                      title: o.diagnostico?.split('\n').first.trim().isNotEmpty == true
                          ? o.diagnostico!.split('\n').first.trim()
                          : o.origen.displayName,
                      subtitle: 'Entrada ${fichaFecha(o.fechaEntrada)}',
                      estado: FichaEstadoPill(text: o.estado.displayName, color: estadoOrdenColor(o.estado)),
                      trailing: GestionFormatters.moneda(o.costoTotal),
                      onTap: () => showOrdenDetailDialog(context, o),
                    ),
              ],
            ),
          ],
        );
      },
    );
  }
}
