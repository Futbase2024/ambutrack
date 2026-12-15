import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:material_ui/material_ui.dart';

/// Barra de herramientas de la pantalla de ITS
class ItsGestionToolbar extends StatelessWidget {
  const ItsGestionToolbar({
    required this.onRegistrar,
    required this.onHistorial,
    required this.onRefresh,
    required this.onPrint,
    super.key,
  });

  /// null si no hay selección o el usuario no puede registrar
  final VoidCallback? onRegistrar;

  /// null si no hay selección
  final VoidCallback? onHistorial;
  final VoidCallback onRefresh;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    return GestionToolbar(
      title: 'ITS (Inspección Técnico-Sanitaria)',
      icon: Icons.health_and_safety,
      groups: <List<GestionToolbarAction>>[
        <GestionToolbarAction>[
          GestionToolbarAction(
            icon: Icons.add,
            label: 'Registrar ITS',
            tooltip: 'Registrar una ITS del vehículo seleccionado',
            primary: true,
            onPressed: onRegistrar,
          ),
          GestionToolbarAction(
            icon: Icons.history,
            label: 'Historial',
            tooltip: 'Historial de ITS del vehículo seleccionado (doble clic / Intro)',
            onPressed: onHistorial,
          ),
        ],
        <GestionToolbarAction>[
          GestionToolbarAction(icon: Icons.refresh, label: 'Actualizar', onPressed: onRefresh),
          GestionToolbarAction(
            icon: Icons.print_outlined,
            label: 'Imprimir',
            tooltip: 'Imprimir o guardar como PDF el listado filtrado',
            onPressed: onPrint,
          ),
        ],
      ],
    );
  }
}

/// Barra de filtros de la pantalla de ITS (búsqueda y estado con contadores)
class ItsGestionFilters extends StatelessWidget {
  const ItsGestionFilters({
    required this.searchController,
    required this.onSearchChanged,
    required this.estado,
    required this.onEstadoChanged,
    required this.contadores,
    required this.columns,
    required this.columnFilters,
    required this.onColumnFiltersChanged,
    required this.onClear,
    super.key,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ItsEstado? estado;
  final ValueChanged<ItsEstado?> onEstadoChanged;

  /// Nº de vehículos en cada estado
  final Map<ItsEstado, int> contadores;
  final List<GestionColumn<ItsEstadoVehiculoEntity>> columns;
  final GestionColumnFilters columnFilters;
  final ValueChanged<GestionColumnFilters> onColumnFiltersChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final int total = contadores.values.fold<int>(0, (int a, int b) => a + b);
    return GestionFilterBar(
      children: <Widget>[
        GestionSearchField(
          controller: searchController,
          onChanged: onSearchChanged,
          hint: 'Buscar matrícula, vehículo, entidad...',
          width: 240,
        ),
        GestionFilterDropdown<ItsEstado?>(
          label: 'Estado',
          value: estado,
          options: <ItsEstado?, String>{
            null: 'Todos ($total)',
            for (final ItsEstado e in ItsEstado.values) e: '${e.etiqueta} (${contadores[e] ?? 0})',
          },
          onChanged: onEstadoChanged,
        ),
        GestionColumnFilterChips<ItsEstadoVehiculoEntity>(
          filters: columnFilters,
          columns: columns,
          onChanged: onColumnFiltersChanged,
        ),
        GestionClearFiltersButton(onPressed: onClear),
      ],
    );
  }
}
