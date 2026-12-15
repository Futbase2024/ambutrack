import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_entrada.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/consulta/taller_consulta_common.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/historial/historial_columns.dart';
import 'package:material_ui/material_ui.dart';

/// Barra de filtros del historial unificado
class HistorialFilters extends StatelessWidget {
  const HistorialFilters({
    required this.searchController,
    required this.filtro,
    required this.vehiculos,
    required this.talleres,
    required this.onChanged,
    required this.columnFilters,
    required this.onColumnFiltersChanged,
    required this.onClear,
    super.key,
  });

  final TextEditingController searchController;
  final HistorialFiltro filtro;

  /// Opciones de vehículo / taller derivadas de los datos
  final Map<String, String> vehiculos;
  final Map<String, String> talleres;
  final ValueChanged<HistorialFiltro> onChanged;
  final GestionColumnFilters columnFilters;
  final ValueChanged<GestionColumnFilters> onColumnFiltersChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return TallerConsultaFilterBar(
      children: <Widget>[
        GestionSearchField(
          controller: searchController,
          width: 240,
          hint: 'Buscar referencia, matrícula, taller...',
          onChanged: (String v) => onChanged(filtro.copyWith(query: v)),
        ),
        GestionFilterDropdown<String>(
          label: 'Tipo',
          value: filtro.tipo,
          options: historialTipoOptions,
          onChanged: (String v) => onChanged(filtro.copyWith(tipo: v)),
        ),
        GestionFilterDropdown<String>(
          label: 'Estado',
          value: filtro.estado,
          options: historialEstadoOptions,
          onChanged: (String v) => onChanged(filtro.copyWith(estado: v)),
        ),
        GestionFilterDropdown<String>(
          label: 'Vehículo',
          value: vehiculos.containsKey(filtro.vehiculo) ? filtro.vehiculo : tallerFiltroTodos,
          options: vehiculos,
          onChanged: (String v) => onChanged(filtro.copyWith(vehiculo: v)),
        ),
        GestionFilterDropdown<String>(
          label: 'Taller',
          value: talleres.containsKey(filtro.taller) ? filtro.taller : tallerFiltroTodos,
          options: talleres,
          onChanged: (String v) => onChanged(filtro.copyWith(taller: v)),
        ),
        TallerDateRangeFilter(
          label: 'Salida',
          rango: filtro.rango,
          onChanged: (DateTimeRange? r) => onChanged(filtro.copyWith(rango: r, clearRango: r == null)),
        ),
        GestionColumnFilterChips<HistorialEntrada>(
          filters: columnFilters,
          columns: historialColumns,
          onChanged: onColumnFiltersChanged,
        ),
        GestionClearFiltersButton(onPressed: onClear),
      ],
    );
  }
}
