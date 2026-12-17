import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/orden_gestion_columns.dart';
import 'package:flutter/material.dart';

/// Barra de filtros de órdenes de reparación
class OrdenGestionFilters extends StatelessWidget {
  const OrdenGestionFilters({
    required this.searchController,
    required this.onSearchChanged,
    required this.estado,
    required this.onEstadoChanged,
    required this.prioridad,
    required this.onPrioridadChanged,
    required this.misOrdenes,
    required this.onMisOrdenesChanged,
    required this.columnFilters,
    required this.onColumnFiltersChanged,
    required this.onClear,
    super.key,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final String estado;
  final ValueChanged<String> onEstadoChanged;
  final PrioridadOrdenReparacion? prioridad;
  final ValueChanged<PrioridadOrdenReparacion?> onPrioridadChanged;

  /// Solo las órdenes asignadas al usuario actual
  final bool misOrdenes;
  final ValueChanged<bool> onMisOrdenesChanged;
  final GestionColumnFilters columnFilters;
  final ValueChanged<GestionColumnFilters> onColumnFiltersChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return GestionFilterBar(
      children: <Widget>[
        GestionSearchField(
          controller: searchController,
          onChanged: onSearchChanged,
          hint: 'Buscar nº orden, matrícula o taller...',
        ),
        GestionFilterDropdown<String>(
          label: 'Estado',
          value: estado,
          options: ordenEstadoFiltroOptions,
          onChanged: onEstadoChanged,
        ),
        GestionFilterDropdown<PrioridadOrdenReparacion?>(
          label: 'Prioridad',
          value: prioridad,
          options: <PrioridadOrdenReparacion?, String>{
            null: 'Todas',
            for (final PrioridadOrdenReparacion p in PrioridadOrdenReparacion.values) p: p.displayName,
          },
          onChanged: onPrioridadChanged,
        ),
        Tooltip(
          message: 'Solo las órdenes asignadas a ti',
          child: FilterChip(
            label: const Text('Mis órdenes'),
            avatar: const Icon(Icons.engineering_outlined, size: 16),
            selected: misOrdenes,
            onSelected: onMisOrdenesChanged,
            showCheckmark: false,
            selectedColor: AppColors.primary.withValues(alpha: 0.12),
            side: BorderSide(color: misOrdenes ? AppColors.primary : AppColors.gray300),
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: misOrdenes ? AppColors.primary : AppColors.gray700,
            ),
            visualDensity: VisualDensity.compact,
          ),
        ),
        GestionColumnFilterChips<OrdenReparacionEntity>(
          filters: columnFilters,
          columns: ordenGestionColumns,
          onChanged: onColumnFiltersChanged,
        ),
        GestionClearFiltersButton(onPressed: onClear),
      ],
    );
  }
}
