import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/kanban/orden_kanban_card.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_ui_helpers.dart';
import 'package:material_ui/material_ui.dart';

/// Columna del tablero para un estado. Acepta las órdenes cuyo estado actual
/// permite pasar a este (ver [transicionesPermitidas]).
class OrdenKanbanColumn extends StatelessWidget {
  const OrdenKanbanColumn({
    required this.estado,
    required this.ordenes,
    required this.selectedId,
    required this.onSelect,
    required this.onOpen,
    required this.onMover,
    this.subtitulo,
    super.key,
  });

  final EstadoOrdenReparacion estado;
  final List<OrdenReparacionEntity> ordenes;
  final String? selectedId;
  final String? subtitulo;
  final ValueChanged<OrdenReparacionEntity> onSelect;
  final ValueChanged<OrdenReparacionEntity> onOpen;
  final void Function(OrdenReparacionEntity orden, EstadoOrdenReparacion destino) onMover;

  @override
  Widget build(BuildContext context) {
    final Color color = estadoOrdenColor(estado);
    return DragTarget<OrdenReparacionEntity>(
      onWillAcceptWithDetails: (DragTargetDetails<OrdenReparacionEntity> d) =>
          transicionesPermitidas(d.data.estado).contains(estado),
      onAcceptWithDetails: (DragTargetDetails<OrdenReparacionEntity> d) => onMover(d.data, estado),
      builder: (BuildContext context, List<OrdenReparacionEntity?> candidatas, List<dynamic> rechazadas) {
        final bool acepta = candidatas.isNotEmpty;
        final bool rechaza = rechazadas.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: acepta ? color.withValues(alpha: 0.08) : AppColors.gray50,
            borderRadius: BorderRadius.circular(AppSizes.radius),
            border: Border.all(
              color: acepta ? color : (rechaza ? AppColors.error.withValues(alpha: 0.5) : AppColors.gray200),
              width: acepta ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _OrdenKanbanColumnHeader(estado: estado, color: color, total: ordenes.length, subtitulo: subtitulo),
              const Divider(height: 1, color: AppColors.gray200),
              Expanded(
                child: ordenes.isEmpty
                    ? const _OrdenKanbanColumnaVacia()
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSizes.paddingSmall),
                        itemCount: ordenes.length,
                        separatorBuilder: (BuildContext context, int i) =>
                            const SizedBox(height: AppSizes.spacingSmall),
                        itemBuilder: (BuildContext context, int i) => OrdenKanbanCard(
                          orden: ordenes[i],
                          selected: ordenes[i].id == selectedId,
                          onSelect: onSelect,
                          onOpen: onOpen,
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Cabecera de la columna: color del estado, nombre y número de órdenes
class _OrdenKanbanColumnHeader extends StatelessWidget {
  const _OrdenKanbanColumnHeader({required this.estado, required this.color, required this.total, this.subtitulo});

  final EstadoOrdenReparacion estado;
  final Color color;
  final int total;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingMedium, AppSizes.paddingSmall, AppSizes.paddingSmall, 6),
      child: Row(
        children: <Widget>[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSizes.spacingSmall),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  estado.displayName,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray800),
                ),
                if (subtitulo != null) Text(subtitulo!, style: const TextStyle(fontSize: 11, color: AppColors.gray500)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
            child: Text(
              '$total',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mensaje de columna sin órdenes
class _OrdenKanbanColumnaVacia extends StatelessWidget {
  const _OrdenKanbanColumnaVacia();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(AppSizes.padding),
        child: Text('Sin órdenes', style: TextStyle(fontSize: 12, color: AppColors.gray400)),
      ),
    );
  }
}
