import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/alertas_mantenimiento_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/alertas_mantenimiento_event.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/alertas_mantenimiento_state.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alerta_gestion_dialog.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alerta_presentacion.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alertas_acciones_masivas.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alertas_agrupadas_view.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alertas_columns.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alertas_detail_panel.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alertas_filters.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/consulta/taller_consulta_common.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/taller_gestion_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Mensaje de confirmación de cada acción
const Map<AccionAlertaMantenimiento, String> _mensajesAccion = <AccionAlertaMantenimiento, String>{
  AccionAlertaMantenimiento.marcarVista: 'Alerta marcada como vista. Volverá a pendiente si empeora.',
  AccionAlertaMantenimiento.posponer: 'Alerta pospuesta. Volverá a pendiente en la fecha indicada o si pasa a crítica.',
  AccionAlertaMantenimiento.reactivar: 'La alerta vuelve a estar pendiente.',
  AccionAlertaMantenimiento.nota: 'Nota guardada.',
};

/// Pantalla de alertas de mantenimiento (persistentes, con estado e histórico)
class AlertasGestionView extends StatefulWidget {
  const AlertasGestionView({super.key});

  @override
  State<AlertasGestionView> createState() => _AlertasGestionViewState();
}

class _AlertasGestionViewState extends State<AlertasGestionView> {
  final TextEditingController _searchController = TextEditingController();
  AlertasFiltro _filtro = const AlertasFiltro();

  /// Filtros por columna (estilo Excel, varios valores por columna)
  GestionColumnFilters _colFilters = const GestionColumnFilters();

  /// Sin ordenación de columna: se respeta el orden por estado/severidad/urgencia del BLoC
  GestionSort _sort = const GestionSort();
  int _page = 0;
  int _pageSize = 25;
  String? _selectedId;
  bool _accionEnCurso = false;

  /// Alertas marcadas con casilla para acciones masivas
  Set<String> _checked = <String>{};

  /// Vista agrupada por vehículo en lugar de la rejilla
  bool _agrupar = false;

  /// Últimos datos cargados (evita parpadeos durante recargas)
  List<AlertaMantenimientoEntity>? _alertas;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AlertaMantenimientoEntity> get _todas => _alertas ?? <AlertaMantenimientoEntity>[];

  /// Alertas con búsqueda y desplegables aplicados (base de los filtros de columna)
  List<AlertaMantenimientoEntity> get _base => _todas.where(_filtro.matches).toList();

  List<AlertaMantenimientoEntity> get _visibles =>
      _sort.apply(_colFilters.apply(_base, alertasColumns), alertasColumns);

  AlertaMantenimientoEntity? get _selected {
    for (final AlertaMantenimientoEntity a in _todas) {
      if (a.id == _selectedId) {
        return a;
      }
    }
    return null;
  }

  void _setFiltro(AlertasFiltro f) => setState(() {
    _filtro = f;
    _page = 0;
  });

  void _onColumnFiltersChanged(GestionColumnFilters f) => setState(() {
    _colFilters = f;
    _page = 0;
  });

  bool get _hasFilters => _filtro.activo || !_colFilters.isEmpty;

  void _clearFilters() {
    _searchController.clear();
    _colFilters = const GestionColumnFilters();
    _setFiltro(const AlertasFiltro());
  }

  void _refresh() => context.read<AlertasMantenimientoBloc>().add(const AlertasMantenimientoLoadRequested());

  void _abrir(AlertaMantenimientoEntity a) {
    debugPrint('🔔 AlertasGestionView: navegando a ${a.tipo.route} (${a.id})');
    context.go(a.tipo.route);
  }

  Future<void> _accion(AlertaMantenimientoEntity a, AccionAlertaMantenimiento accion) async {
    AlertaGestionResultado? datos;
    if (accion == AccionAlertaMantenimiento.posponer || accion == AccionAlertaMantenimiento.nota) {
      datos = await showAlertaGestionDialog(context, alerta: a, posponer: accion == AccionAlertaMantenimiento.posponer);
      if (datos == null || !mounted) {
        return;
      }
    }
    setState(() => _accionEnCurso = true);
    context.read<AlertasMantenimientoBloc>().add(
      AlertasMantenimientoAccionRequested(id: a.id, accion: accion, hasta: datos?.hasta, nota: datos?.nota),
    );
  }

  /// IDs marcados que siguen visibles y sin resolver (los únicos gestionables)
  List<String> _marcadasGestionables(List<AlertaMantenimientoEntity> visibles) => visibles
      .where((AlertaMantenimientoEntity a) => a.abierta && _checked.contains(a.id))
      .map((AlertaMantenimientoEntity a) => a.id)
      .toList();

  Future<void> _accionMasiva(List<String> ids, AccionAlertaMantenimiento accion) async {
    final AlertasMantenimientoAccionMasivaRequested? evento = await pedirAccionMasivaAlertas(
      context,
      accion: accion,
      ids: ids,
    );
    if (evento == null || !mounted) {
      return;
    }
    setState(() => _accionEnCurso = true);
    context.read<AlertasMantenimientoBloc>().add(evento);
  }

  void _onStateChanged(BuildContext context, AlertasMantenimientoState state) {
    if (state is AlertasMantenimientoLoaded) {
      setState(() {
        _alertas = state.alertas;
        _accionEnCurso = false;
      });
    }
    if (state is AlertasMantenimientoAccionMasivaResult) {
      setState(() => _checked = <String>{});
      mostrarResultadoAccionMasiva(context, state);
    } else if (state is AlertasMantenimientoAccionSuccess) {
      showResultDialog(
        context: context,
        title: 'Alerta actualizada',
        message: _mensajesAccion[state.accion]!,
        type: ResultType.success,
        durationMs: 1800,
      );
    } else if (state is AlertasMantenimientoAccionFailure) {
      showResultDialog(
        context: context,
        title: 'No se pudo actualizar la alerta',
        message: 'La acción no se ha aplicado.',
        details: state.message,
        type: ResultType.error,
      );
    } else if (state is AlertasMantenimientoLoaded && state.refrescoFallido) {
      showResultDialog(
        context: context,
        title: 'Alertas sin recalcular',
        message: 'No se pudo recalcular en el servidor; se muestran las alertas del último cálculo.',
        type: ResultType.warning,
      );
    } else if (state is AlertasMantenimientoError && _alertas != null) {
      showResultDialog(
        context: context,
        title: 'Error en alertas',
        message: 'No se pudieron cargar las alertas de mantenimiento.',
        details: state.message,
        type: ResultType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AlertasMantenimientoBloc, AlertasMantenimientoState>(
      listener: _onStateChanged,
      builder: (BuildContext context, AlertasMantenimientoState state) {
        final List<AlertaMantenimientoEntity> visibles = _visibles;
        final AlertaMantenimientoEntity? selected = _selected;
        final List<String> marcadas = _marcadasGestionables(visibles);
        return GestionLayout(
          toolbar: TallerConsultaToolbar(
            title: 'Alertas de Mantenimiento',
            icon: Icons.notifications_active_outlined,
            onRefresh: _refresh,
            onPrint: visibles.isEmpty ? null : () => imprimirAlertas(visibles),
            extraActions: <GestionToolbarAction>[
              GestionToolbarAction(
                icon: Icons.open_in_new,
                label: 'Abrir',
                tooltip: 'Abrir la pantalla relacionada con la alerta (doble clic / Intro)',
                onPressed: selected == null ? null : () => _abrir(selected),
              ),
              GestionToolbarAction(
                icon: Icons.done_all,
                label: marcadas.isEmpty ? 'Marcar vistas' : 'Marcar vistas (${marcadas.length})',
                tooltip: 'Marcar como vistas las alertas seleccionadas con la casilla',
                onPressed: marcadas.isEmpty
                    ? null
                    : () => _accionMasiva(marcadas, AccionAlertaMantenimiento.marcarVista),
              ),
              GestionToolbarAction(
                icon: Icons.snooze_outlined,
                label: marcadas.isEmpty ? 'Posponer' : 'Posponer (${marcadas.length})',
                tooltip: 'Posponer hasta una fecha las alertas seleccionadas con la casilla',
                onPressed: marcadas.isEmpty ? null : () => _accionMasiva(marcadas, AccionAlertaMantenimiento.posponer),
              ),
              GestionToolbarAction(
                icon: Icons.local_shipping_outlined,
                label: 'Por vehículo',
                tooltip: _agrupar ? 'Volver a la rejilla' : 'Agrupar las alertas por vehículo',
                active: _agrupar,
                onPressed: () => setState(() => _agrupar = !_agrupar),
              ),
            ],
          ),
          filterBar: AlertasFilters(
            searchController: _searchController,
            filtro: _filtro,
            onChanged: _setFiltro,
            columnFilters: _colFilters,
            onColumnFiltersChanged: _onColumnFiltersChanged,
            onClear: _hasFilters ? _clearFilters : null,
          ),
          content: _agrupar && _alertas != null
              ? AlertasAgrupadasView(
                  alertas: visibles,
                  checkedIds: _checked,
                  onCheckedChanged: (Set<String> ids) => setState(() => _checked = ids),
                  selectedId: _selectedId,
                  onSelect: (AlertaMantenimientoEntity a) => setState(() => _selectedId = a.id),
                  onOpen: _abrir,
                )
              : TallerGestionGridContent<AlertaMantenimientoEntity>(
                  hasData: _alertas != null,
                  isLoading: state is AlertasMantenimientoLoading || _accionEnCurso,
                  errorTitle: 'Error al cargar alertas',
                  errorMessage: state is AlertasMantenimientoError ? state.message : null,
                  columns: alertasColumns,
                  rows: tallerPageOf(visibles, _page, _pageSize),
                  rowId: (AlertaMantenimientoEntity a) => a.id,
                  firstRowNumber: _page * _pageSize + 1,
                  selectedId: _selectedId,
                  sort: _sort,
                  emptyMessage: _hasFilters
                      ? 'Ninguna alerta coincide con los filtros'
                      : 'No hay alertas de mantenimiento sin resolver',
                  onSelect: (AlertaMantenimientoEntity a) => setState(() => _selectedId = a.id),
                  onActivate: _abrir,
                  onSort: (GestionSort s) => setState(() => _sort = s),
                  onRetry: _refresh,
                  filters: _colFilters,
                  onFiltersChanged: _onColumnFiltersChanged,
                  filterSource: _base,
                  checkedIds: _checked,
                  onCheckedChanged: (Set<String> ids) => setState(() => _checked = ids),
                ),
          detailPanel: AlertasDetailPanel(alerta: selected, onAbrir: _abrir, onAccion: _accion),
          statusBar: GestionStatusBar(
            items: resumenAlertas(_todas, visibles),
            pagination: _agrupar
                ? null
                : GestionPagination(
                    page: _page,
                    pageSize: _pageSize,
                    totalItems: visibles.length,
                    onPageChanged: (int p) => setState(() => _page = p),
                    onPageSizeChanged: (int s) => setState(() {
                      _pageSize = s;
                      _page = 0;
                    }),
                  ),
          ),
        );
      },
    );
  }
}
