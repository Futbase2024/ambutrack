import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_datos.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Unidades que se listan en la tarjeta (el resto en "Ver todas")
const int _kMaxUnidades = 6;

/// Estado de la flota: matrícula, tipo, tripulación en turno y estado operativo
class EstadoFlotaCard extends StatelessWidget {
  const EstadoFlotaCard({required this.flota, super.key});

  final List<VehiculoPanel> flota;

  @override
  Widget build(BuildContext context) {
    final List<VehiculoPanel> visibles = flota.take(_kMaxUnidades).toList();
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          PanelCardHeader(
            title: 'Estado de la flota',
            subtitle: '${flota.length} ${flota.length == 1 ? 'unidad' : 'unidades'} en tiempo real',
            trailing: PanelLink(label: 'Ver todas', onTap: () => context.go('/vehiculos')),
          ),
          const SizedBox(height: 12),
          if (visibles.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No hay vehículos registrados',
                style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
              ),
            )
          else
            for (int i = 0; i < visibles.length; i++) _FilaVehiculo(vehiculo: visibles[i], separador: i > 0),
        ],
      ),
    );
  }
}

class _FilaVehiculo extends StatelessWidget {
  const _FilaVehiculo({required this.vehiculo, required this.separador});

  final VehiculoPanel vehiculo;
  final bool separador;

  @override
  Widget build(BuildContext context) {
    final bool sinDotacion = vehiculo.tripulacion.isEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: separador ? const Border(top: BorderSide(color: AppColors.outline)) : null,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(vehiculo.matricula, style: AppTypography.monoCode),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        vehiculo.clasificacion,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label,
                      ),
                    ),
                  ],
                ),
                Text(
                  sinDotacion ? 'Sin dotación asignada' : vehiculo.tripulacion.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _EstadoVehiculoPill(estado: vehiculo.estado),
        ],
      ),
    );
  }
}

class _EstadoVehiculoPill extends StatelessWidget {
  const _EstadoVehiculoPill({required this.estado});

  final EstadoVehiculoPanel estado;

  @override
  Widget build(BuildContext context) {
    switch (estado) {
      case EstadoVehiculoPanel.enServicio:
        return PanelPill(text: estado.label, color: AppColors.info, background: AppColors.infoSoft, dot: true);
      case EstadoVehiculoPanel.disponible:
        return PanelPill(text: estado.label, color: AppColors.success, background: AppColors.successSoft, dot: true);
      case EstadoVehiculoPanel.taller:
        return PanelPill(text: estado.label, color: AppColors.warning, background: AppColors.warningSoft, dot: true);
      case EstadoVehiculoPanel.fueraServicio:
        return PanelPill(text: estado.label, color: AppColors.error, background: AppColors.errorSoft, dot: true);
    }
  }
}
