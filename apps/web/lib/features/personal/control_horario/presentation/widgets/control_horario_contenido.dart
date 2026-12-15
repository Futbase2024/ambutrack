import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:material_ui/material_ui.dart';

/// Rejilla genérica del control horario con barra de recarga
class ControlHorarioRejilla<T> extends StatelessWidget {
  const ControlHorarioRejilla({
    required this.columns,
    required this.rows,
    required this.filterSource,
    required this.rowId,
    required this.selectedId,
    required this.onSelect,
    required this.sort,
    required this.onSort,
    required this.filters,
    required this.onFiltersChanged,
    required this.firstRowNumber,
    required this.emptyMessage,
    required this.recargando,
    super.key,
  });

  final List<GestionColumn<T>> columns;
  final List<T> rows;
  final List<T> filterSource;
  final String Function(T) rowId;
  final String? selectedId;
  final ValueChanged<T> onSelect;
  final GestionSort sort;
  final ValueChanged<GestionSort> onSort;
  final GestionColumnFilters filters;
  final ValueChanged<GestionColumnFilters> onFiltersChanged;
  final int firstRowNumber;
  final String emptyMessage;
  final bool recargando;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        GestionGrid<T>(
          columns: columns,
          rows: rows,
          filters: filters,
          onFiltersChanged: onFiltersChanged,
          filterSource: filterSource,
          rowId: rowId,
          selectedId: selectedId,
          onSelect: onSelect,
          sort: sort,
          onSort: onSort,
          firstRowNumber: firstRowNumber,
          emptyMessage: emptyMessage,
        ),
        if (recargando) const Positioned(left: 0, right: 0, top: 0, child: LinearProgressIndicator(minHeight: 2)),
      ],
    );
  }
}

/// Carga inicial o error sin datos
class ControlHorarioSinDatos extends StatelessWidget {
  const ControlHorarioSinDatos({required this.error, required this.onRetry, super.key});

  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (error == null) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.error_outline, color: AppColors.error, size: 48),
          const SizedBox(height: 12),
          const Text(
            'No se pudo cargar el control horario',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            error!,
            style: const TextStyle(color: AppColors.gray600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
        ],
      ),
    );
  }
}
