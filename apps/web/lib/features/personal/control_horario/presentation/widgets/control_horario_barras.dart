import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion_frame/gestion_frame.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:material_ui/material_ui.dart';

/// Pestañas del control horario
enum ControlHorarioTab {
  hoy('Hoy', Icons.today),
  jornadas('Jornadas', Icons.view_list),
  resumen('Resumen mensual', Icons.insights),
  incidencias('Incidencias', Icons.report_problem_outlined);

  const ControlHorarioTab(this.etiqueta, this.icono);

  final String etiqueta;
  final IconData icono;
}

/// Barra de herramientas: pestañas, periodo, refresco e informes
class ControlHorarioToolbar extends StatelessWidget {
  const ControlHorarioToolbar({
    required this.tab,
    required this.mes,
    required this.incidencias,
    required this.onTab,
    required this.onMes,
    required this.onRefrescar,
    required this.onExcel,
    required this.onPdfResumen,
    required this.onRegistroPersona,
    required this.onRegistroPlantilla,
    super.key,
  });

  final ControlHorarioTab tab;
  final DateTime mes;
  final int incidencias;
  final ValueChanged<ControlHorarioTab> onTab;
  final ValueChanged<int> onMes;
  final VoidCallback onRefrescar;
  final VoidCallback? onExcel;
  final VoidCallback? onPdfResumen;

  /// Null si no hay persona seleccionada
  final VoidCallback? onRegistroPersona;
  final VoidCallback? onRegistroPlantilla;

  @override
  Widget build(BuildContext context) {
    final bool hoy = tab == ControlHorarioTab.hoy;
    return GestionToolbar(
      title: 'Control Horario',
      icon: Icons.access_time,
      groups: <List<GestionToolbarAction>>[
        <GestionToolbarAction>[GestionToolbarAction(icon: Icons.refresh, label: 'Refrescar', onPressed: onRefrescar)],
        <GestionToolbarAction>[
          GestionToolbarAction(
            icon: Icons.badge_outlined,
            label: 'Registro jornada',
            tooltip: 'Registro de jornada mensual (PDF con firmas) de la persona seleccionada',
            primary: true,
            onPressed: hoy ? null : onRegistroPersona,
          ),
          GestionToolbarAction(
            icon: Icons.groups_outlined,
            label: 'Registro plantilla',
            tooltip: 'Registro de jornada de toda la plantilla del mes (un PDF, una hoja por persona)',
            onPressed: hoy ? null : onRegistroPlantilla,
          ),
          GestionToolbarAction(
            icon: Icons.table_view_outlined,
            label: 'Excel',
            tooltip: 'Jornadas, resumen, horas extra y puntualidad',
            onPressed: onExcel,
          ),
          GestionToolbarAction(
            icon: Icons.picture_as_pdf_outlined,
            label: 'Informe PDF',
            tooltip: 'Resumen, horas extra y puntualidad',
            onPressed: onPdfResumen,
          ),
        ],
      ],
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GestionSegmentedSelector<ControlHorarioTab>(
            selected: tab,
            options: <GestionSegmentOption<ControlHorarioTab>>[
              for (final ControlHorarioTab t in ControlHorarioTab.values)
                GestionSegmentOption<ControlHorarioTab>(
                  value: t,
                  icon: t.icono,
                  label: t == ControlHorarioTab.incidencias && incidencias > 0
                      ? '${t.etiqueta} ($incidencias)'
                      : t.etiqueta,
                ),
            ],
            onChanged: onTab,
          ),
          const SizedBox(width: 10),
          if (hoy)
            GestionDotLabel(
              label: 'En directo · ${JornadaFormato.fechaCorta(DateTime.now())}',
              color: AppColors.success,
            )
          else
            GestionPeriodNavigator(
              label: JornadaFormato.mes(mes),
              previousTooltip: 'Mes anterior',
              nextTooltip: 'Mes siguiente',
              onPrevious: () => onMes(-1),
              onNext: () => onMes(1),
            ),
        ],
      ),
    );
  }
}

/// Filtros: búsqueda + filtro propio de la pestaña
class ControlHorarioFiltros extends StatelessWidget {
  const ControlHorarioFiltros({
    required this.tab,
    required this.searchController,
    required this.onSearch,
    required this.soloIncidencias,
    required this.onSoloIncidencias,
    required this.verResueltas,
    required this.onVerResueltas,
    required this.onLimpiar,
    super.key,
  });

  final ControlHorarioTab tab;
  final TextEditingController searchController;
  final ValueChanged<String> onSearch;
  final bool soloIncidencias;
  final ValueChanged<bool> onSoloIncidencias;
  final bool verResueltas;
  final ValueChanged<bool> onVerResueltas;
  final VoidCallback? onLimpiar;

  @override
  Widget build(BuildContext context) {
    return GestionFilterBar(
      children: <Widget>[
        GestionSearchField(controller: searchController, onChanged: onSearch, hint: 'Buscar persona...'),
        if (tab == ControlHorarioTab.jornadas)
          GestionFilterDropdown<bool>(
            label: 'Mostrar',
            value: soloIncidencias,
            options: const <bool, String>{false: 'Todas las jornadas', true: 'Solo con incidencias'},
            onChanged: onSoloIncidencias,
          ),
        if (tab == ControlHorarioTab.incidencias)
          GestionFilterDropdown<bool>(
            label: 'Mostrar',
            value: verResueltas,
            options: const <bool, String>{false: 'Pendientes', true: 'Pendientes y resueltas'},
            onChanged: onVerResueltas,
          ),
        if (onLimpiar != null) GestionClearFiltersButton(onPressed: onLimpiar!),
      ],
    );
  }
}
