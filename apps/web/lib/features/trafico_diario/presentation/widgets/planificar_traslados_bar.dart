import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_kpi_bar.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_tipo_selector.dart';
import 'package:flutter/material.dart';

/// Barra única de la planificación (38 px):
///
/// ```
/// ◀ LUN 14/12 ▶ 📅 │ Todos 6 │ Sin asignar 6 … (⏰ Urgentes 4) filtros… ‖ 2 marcados [Asignar] ✕ │ ⟳ ▦ ⏱ 🗺 👥 ⛶ [Generar]
/// ```
///
/// [inicio] y [fin] los pone la página (día y acciones). Las pestañas y los
/// avisos filtran la rejilla; las acciones sobre los traslados marcados solo
/// aparecen si hay alguno.
class PlanificarTrasladosBar extends StatelessWidget {
  const PlanificarTrasladosBar({
    required this.analisis,
    required this.rapido,
    required this.onRapidoChanged,
    required this.seleccionados,
    required this.columns,
    required this.filters,
    required this.onFiltersChanged,
    required this.onLimpiarSeleccion,
    required this.onAsignar,
    this.onDesasignar,
    this.inicio,
    this.fin,
    super.key,
  });

  final PlanificacionAnalisis analisis;
  final FiltroRapidoPlanificacion? rapido;
  final ValueChanged<FiltroRapidoPlanificacion?> onRapidoChanged;
  final int seleccionados;
  final List<GestionColumn<TrasladoEntity>> columns;
  final GestionColumnFilters filters;
  final ValueChanged<GestionColumnFilters> onFiltersChanged;
  final VoidCallback onLimpiarSeleccion;
  final VoidCallback onAsignar;

  /// Quitar conductor a los marcados (null = sin botón)
  final VoidCallback? onDesasignar;

  /// Delante de las pestañas (selector de día)
  final Widget? inicio;

  /// Pegado a la derecha (acciones de la pantalla)
  final Widget? fin;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        children: <Widget>[
          if (inicio != null) Padding(padding: const EdgeInsets.only(left: 6), child: inicio),
          // Fuera del desplazamiento: siempre visible aunque las pestañas no quepan
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 4),
            child: PlanificarTipoSelector(columns: columns, filters: filters, onFiltersChanged: onFiltersChanged),
          ),
          Expanded(
            // Si no cabe, se desplaza en horizontal en lugar de desbordarse
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 4, right: 8),
              child: Row(
                children: <Widget>[
                  PlanificarEstadoTabs(analisis: analisis, activo: rapido, onChanged: onRapidoChanged),
                  PlanificarAlertas(analisis: analisis, activo: rapido, onChanged: onRapidoChanged),
                  const SizedBox(width: 12),
                  GestionColumnFilterChips<TrasladoEntity>(
                    filters: filters,
                    columns: columns,
                    onChanged: onFiltersChanged,
                  ),
                  if (!filters.isEmpty) ...<Widget>[
                    const SizedBox(width: 8),
                    GestionClearFiltersButton(onPressed: () => onFiltersChanged(const GestionColumnFilters())),
                  ],
                ],
              ),
            ),
          ),
          if (seleccionados > 0)
            _AccionesMarcados(
              seleccionados: seleccionados,
              onAsignar: onAsignar,
              onDesasignar: onDesasignar,
              onLimpiar: onLimpiarSeleccion,
            ),
          if (fin != null) Padding(padding: const EdgeInsets.only(right: 6), child: fin),
        ],
      ),
    );
  }
}

/// Acciones sobre los marcados ("2 marcados · Asignar · Desasignar · ✕"), pegadas a la derecha
class _AccionesMarcados extends StatelessWidget {
  const _AccionesMarcados({
    required this.seleccionados,
    required this.onAsignar,
    required this.onDesasignar,
    required this.onLimpiar,
  });

  final int seleccionados;
  final VoidCallback onAsignar;
  final VoidCallback? onDesasignar;
  final VoidCallback onLimpiar;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? desasignar = onDesasignar;
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 6),
      decoration: const BoxDecoration(
        color: AppColors.primarySurface,
        border: Border(left: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        children: <Widget>[
          Tooltip(
            message: 'También puedes arrastrarlos sobre un conductor del panel',
            child: Text(
              '$seleccionados marcado${seleccionados == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: onAsignar,
            icon: const Icon(Icons.person_add_alt_1_outlined, size: 15),
            label: const Text('Asignar'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              minimumSize: const Size(0, 28),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
          if (desasignar != null) ...<Widget>[
            const SizedBox(width: 6),
            OutlinedButton.icon(
              onPressed: desasignar,
              icon: const Icon(Icons.person_remove_outlined, size: 15),
              label: const Text('Desasignar'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.gray700,
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.gray300),
                minimumSize: const Size(0, 28),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              ),
            ),
          ],
          IconButton(
            tooltip: 'Desmarcar todos',
            visualDensity: VisualDensity.compact,
            onPressed: onLimpiar,
            icon: const Icon(Icons.close, size: 16, color: AppColors.gray600),
          ),
        ],
      ),
    );
  }
}
