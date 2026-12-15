import 'dart:math' as math;

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/kanban/orden_kanban_column.dart';
import 'package:material_ui/material_ui.dart';

/// Estados que aparecen como columnas del tablero (las anuladas quedan fuera)
const List<EstadoOrdenReparacion> kEstadosTablero = <EstadoOrdenReparacion>[
  EstadoOrdenReparacion.abierta,
  EstadoOrdenReparacion.enProceso,
  EstadoOrdenReparacion.esperandoRepuestos,
  EstadoOrdenReparacion.finalizada,
  EstadoOrdenReparacion.cerrada,
];

/// Solo se muestran las órdenes cerradas en los últimos días indicados
const int kDiasCerradasTablero = 30;

/// Ancho mínimo de cada columna; por debajo, el tablero hace scroll horizontal
const double _kAnchoMinimoColumna = 240;

/// Tablero Kanban de órdenes de reparación: una columna por estado.
/// Arrastrar una tarjeta a otra columna cambia su estado (si la transición
/// está permitida).
class OrdenKanbanBoard extends StatelessWidget {
  const OrdenKanbanBoard({
    required this.ordenes,
    required this.selectedId,
    required this.onSelect,
    required this.onOpen,
    required this.onMover,
    super.key,
  });

  final List<OrdenReparacionEntity> ordenes;
  final String? selectedId;
  final ValueChanged<OrdenReparacionEntity> onSelect;
  final ValueChanged<OrdenReparacionEntity> onOpen;
  final void Function(OrdenReparacionEntity orden, EstadoOrdenReparacion destino) onMover;

  @override
  Widget build(BuildContext context) {
    final DateTime limiteCerradas = DateTime.now().subtract(const Duration(days: kDiasCerradasTablero));
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double ancho = math.max(constraints.maxWidth, _kAnchoMinimoColumna * kEstadosTablero.length);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: ancho,
            height: constraints.maxHeight,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.paddingSmall),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final EstadoOrdenReparacion estado in kEstadosTablero)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSizes.spacingXs),
                        child: OrdenKanbanColumn(
                          estado: estado,
                          ordenes: ordenesDeColumna(ordenes, estado, limiteCerradas),
                          subtitulo: estado == EstadoOrdenReparacion.cerrada
                              ? 'Últimos $kDiasCerradasTablero días'
                              : null,
                          selectedId: selectedId,
                          onSelect: onSelect,
                          onOpen: onOpen,
                          onMover: onMover,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Órdenes de una columna: primero las de mayor prioridad y, a igual
/// prioridad, las que llevan más tiempo en taller. Las cerradas se limitan a
/// las recientes para que la columna no crezca sin fin.
List<OrdenReparacionEntity> ordenesDeColumna(
  List<OrdenReparacionEntity> ordenes,
  EstadoOrdenReparacion estado,
  DateTime limiteCerradas,
) {
  return ordenes.where((OrdenReparacionEntity o) {
    if (o.estado != estado) {
      return false;
    }
    if (estado != EstadoOrdenReparacion.cerrada) {
      return true;
    }
    return (o.fechaCierre ?? o.updatedAt ?? o.fechaEntrada).isAfter(limiteCerradas);
  }).toList()..sort((OrdenReparacionEntity a, OrdenReparacionEntity b) {
    final int porPrioridad = b.prioridad.index.compareTo(a.prioridad.index);
    return porPrioridad != 0 ? porPrioridad : a.fechaEntrada.compareTo(b.fechaEntrada);
  });
}
