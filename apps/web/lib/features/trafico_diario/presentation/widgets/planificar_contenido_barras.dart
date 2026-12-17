import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_filtros.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_tipo_selector.dart';
import 'package:flutter/material.dart';

// Barras sueltas del cuerpo de la planificación (fuera de la tabla)

/// Selector Ida/Vuelta del mapa, enlazado con el filtro de la columna I/V de la tabla
class PlanificarTipoMapa extends StatelessWidget {
  const PlanificarTipoMapa({required this.filtros, required this.onFiltros, required this.columns, super.key});

  final PlanificarFiltros filtros;
  final ValueChanged<PlanificarFiltros> onFiltros;
  final List<GestionColumn<TrasladoEntity>> columns;

  @override
  Widget build(BuildContext context) {
    return PlanificarTipoSelector(
      columns: columns,
      filters: filtros.columnas,
      onFiltersChanged: (GestionColumnFilters f) => onFiltros(filtros.conColumnas(f)),
    );
  }
}

/// Barra con el día y las acciones en cronograma y mapa (la tabla la lleva dentro)
class PlanificarBarraSuelta extends StatelessWidget {
  const PlanificarBarraSuelta({required this.inicio, required this.fin, this.tipo, super.key});

  final Widget inicio;
  final Widget fin;

  /// Selector Ida/Vuelta (solo en el mapa)
  final Widget? tipo;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Row(
        children: <Widget>[
          inicio,
          if (tipo != null) Padding(padding: const EdgeInsets.only(left: 8), child: tipo),
          const Spacer(),
          fin,
        ],
      ),
    );
  }
}

/// Franja fina bajo la tabla para volver a mostrar los conductores de turno
class PlanificarPanelOcultoBarra extends StatelessWidget {
  const PlanificarPanelOcultoBarra({required this.total, required this.onAbrir, super.key});

  final int total;
  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primarySurface,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onAbrir,
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          height: 26,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(Icons.keyboard_double_arrow_up, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                'MOSTRAR CONDUCTORES DE TURNO ($total)',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
