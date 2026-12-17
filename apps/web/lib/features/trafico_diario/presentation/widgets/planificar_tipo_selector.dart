import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:flutter/material.dart';

/// Etiqueta de la columna de tipo en la rejilla de planificación
const String kColumnaTipoTraslado = 'I/V';

/// Selector rápido "Ambas · Ida · Vuelta" de la barra de planificación.
///
/// No guarda estado propio: lee y escribe el filtro de la columna "I/V", así
/// queda sincronizado con el embudo de la cabecera y con los chips de filtro.
class PlanificarTipoSelector extends StatelessWidget {
  const PlanificarTipoSelector({
    required this.columns,
    required this.filters,
    required this.onFiltersChanged,
    super.key,
  });

  final List<GestionColumn<TrasladoEntity>> columns;
  final GestionColumnFilters filters;
  final ValueChanged<GestionColumnFilters> onFiltersChanged;

  static const String _ida = 'IDA';
  static const String _vuelta = 'VUELTA';

  @override
  Widget build(BuildContext context) {
    final int index = columns.indexWhere((GestionColumn<TrasladoEntity> c) => c.label == kColumnaTipoTraslado);
    if (index < 0) {
      return const SizedBox.shrink();
    }
    final Set<String>? sel = filters.of(index);
    final String? activo = sel != null && sel.length == 1 ? sel.first : null;

    void elegir(String? tipo) =>
        onFiltersChanged(filters.withColumn(index, tipo == null ? null : <String>{tipo}));

    return Container(
      height: 26,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Segmento(label: 'Ambas', activo: activo == null, onTap: () => elegir(null)),
          _Segmento(label: 'Ida', activo: activo == _ida, onTap: () => elegir(_ida)),
          _Segmento(label: 'Vuelta', activo: activo == _vuelta, onTap: () => elegir(_vuelta)),
        ],
      ),
    );
  }
}

class _Segmento extends StatelessWidget {
  const _Segmento({required this.label, required this.activo, required this.onTap});

  final String label;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: activo ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
          border: activo ? Border.all(color: AppColors.gray300) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
            color: activo ? AppColors.primary : AppColors.gray600,
          ),
        ),
      ),
    );
  }
}
