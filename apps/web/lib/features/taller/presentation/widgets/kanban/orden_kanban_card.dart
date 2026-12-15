import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_ui_helpers.dart';
import 'package:material_ui/material_ui.dart';

/// Ancho de la tarjeta mientras se arrastra
const double _kAnchoArrastre = 240;

/// Tarjeta de una orden en el tablero. Se puede arrastrar a otra columna
/// si el estado actual admite alguna transición.
class OrdenKanbanCard extends StatelessWidget {
  const OrdenKanbanCard({
    required this.orden,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
    super.key,
  });

  final OrdenReparacionEntity orden;
  final bool selected;
  final ValueChanged<OrdenReparacionEntity> onSelect;
  final ValueChanged<OrdenReparacionEntity> onOpen;

  @override
  Widget build(BuildContext context) {
    final Widget tarjeta = OrdenKanbanCardBody(
      orden: orden,
      selected: selected,
      onTap: () => onSelect(orden),
      onDoubleTap: () => onOpen(orden),
    );
    if (transicionesPermitidas(orden.estado).isEmpty) {
      return tarjeta;
    }
    return Draggable<OrdenReparacionEntity>(
      data: orden,
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: _kAnchoArrastre,
          child: Opacity(opacity: 0.92, child: OrdenKanbanCardBody(orden: orden, selected: true)),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: tarjeta),
      child: MouseRegion(cursor: SystemMouseCursors.grab, child: tarjeta),
    );
  }
}

/// Contenido visual de la tarjeta (número, prioridad, vehículo, taller, coste)
class OrdenKanbanCardBody extends StatelessWidget {
  const OrdenKanbanCardBody({required this.orden, required this.selected, this.onTap, this.onDoubleTap, super.key});

  final OrdenReparacionEntity orden;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final String? diagnostico = orden.diagnostico?.trim();
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: InkWell(
        onTap: onTap,
        onDoubleTap: onDoubleTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        child: Container(
          padding: const EdgeInsets.all(AppSizes.paddingSmall + 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            border: Border.all(color: selected ? AppColors.primary : AppColors.gray200, width: selected ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      orden.numeroOrden.isEmpty ? 'Sin número' : orden.numeroOrden,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900),
                    ),
                  ),
                  OrdenColorBadge(label: orden.prioridad.displayName, color: prioridadOrdenColor(orden.prioridad)),
                ],
              ),
              const SizedBox(height: AppSizes.spacingSmall),
              _OrdenKanbanDato(
                icon: Icons.local_shipping_outlined,
                texto: orden.vehiculoMatricula ?? '-',
                fuerte: true,
              ),
              if ((orden.tallerNombre ?? '').isNotEmpty)
                _OrdenKanbanDato(icon: Icons.store_mall_directory_outlined, texto: orden.tallerNombre!),
              if (diagnostico != null && diagnostico.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSizes.spacingXs),
                Text(
                  diagnostico,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.gray700, height: 1.3),
                ),
              ],
              const SizedBox(height: AppSizes.spacingSmall),
              Row(
                children: <Widget>[
                  const Icon(Icons.event_outlined, size: 13, color: AppColors.gray500),
                  const SizedBox(width: AppSizes.spacingXs),
                  Text(formatFecha(orden.fechaEntrada), style: const TextStyle(fontSize: 11, color: AppColors.gray500)),
                  const Spacer(),
                  Text(
                    formatEuros(orden.costoTotal),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.gray800),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Línea de dato con icono dentro de la tarjeta
class _OrdenKanbanDato extends StatelessWidget {
  const _OrdenKanbanDato({required this.icon, required this.texto, this.fuerte = false});

  final IconData icon;
  final String texto;
  final bool fuerte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 14, color: AppColors.gray500),
          const SizedBox(width: AppSizes.spacingXs),
          Expanded(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fuerte ? 13 : 12,
                fontWeight: fuerte ? FontWeight.w600 : FontWeight.w400,
                color: fuerte ? AppColors.gray800 : AppColors.gray600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
