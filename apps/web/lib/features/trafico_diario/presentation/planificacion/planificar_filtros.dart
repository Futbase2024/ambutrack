import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/context_menu/custom_context_menu.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_kpi_bar.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslados_columns.dart';

/// Filtros de la planificación que comparten tabla, mapa y barra:
/// pestaña de estado o aviso ([rapido]) y filtros por columna (incluido Ida/Vuelta).
///
/// Viven en la página para que no se pierdan al cambiar de vista.
class PlanificarFiltros {
  const PlanificarFiltros({this.columnas = const GestionColumnFilters(), this.rapido});

  final GestionColumnFilters columnas;
  final FiltroRapidoPlanificacion? rapido;

  PlanificarFiltros conColumnas(GestionColumnFilters c) => PlanificarFiltros(columnas: c, rapido: rapido);

  PlanificarFiltros conRapido(FiltroRapidoPlanificacion? r) => PlanificarFiltros(columnas: columnas, rapido: r);

  /// Traslados que pasan la pestaña/aviso activo (base para los filtros de columna)
  List<TrasladoEntity> base(List<TrasladoEntity> traslados, PlanificacionAnalisis analisis) {
    final FiltroRapidoPlanificacion? r = rapido;
    return r == null ? traslados : traslados.where((TrasladoEntity t) => r.acepta(t, analisis)).toList();
  }

  /// Traslados que se ven en pantalla con todos los filtros aplicados
  List<TrasladoEntity> aplicar(
    List<TrasladoEntity> traslados,
    List<GestionColumn<TrasladoEntity>> columns,
    PlanificacionAnalisis analisis,
  ) =>
      columnas.apply(base(traslados, analisis), columns);
}

/// Columnas de la rejilla sin menú contextual: sirven para filtrar fuera de la tabla
List<GestionColumn<TrasladoEntity>> columnasFiltroPlanificacion(
  PlanificarTrasladoValores valores,
  PlanificacionAnalisis analisis,
) =>
    planificarTrasladosColumns(valores: valores, analisis: analisis, menu: (TrasladoEntity _) => const <ContextMenuOption>[]);
