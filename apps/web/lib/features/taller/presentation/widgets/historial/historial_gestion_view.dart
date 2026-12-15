import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_entrada.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_reparaciones_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_reparaciones_event.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_reparaciones_state.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/consulta/taller_consulta_common.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/taller_gestion_common.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/historial/historial_columns.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/historial/historial_detail_panel.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/historial/historial_filters.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const String _rutaOrdenes = '/taller/ordenes-reparacion';

/// Pantalla de consulta del historial unificado: reparaciones, mantenimientos e ITV
class HistorialGestionView extends StatefulWidget {
  const HistorialGestionView({super.key});

  @override
  State<HistorialGestionView> createState() => _HistorialGestionViewState();
}

class _HistorialGestionViewState extends State<HistorialGestionView> {
  final TextEditingController _searchController = TextEditingController();
  HistorialFiltro _filtro = const HistorialFiltro();

  /// Filtros por columna (estilo Excel, varios valores por columna)
  GestionColumnFilters _colFilters = const GestionColumnFilters();

  /// Orden por defecto: salida más reciente primero (columna 7)
  GestionSort _sort = const GestionSort(columnIndex: 7, ascending: false);
  int _page = 0;
  int _pageSize = 25;
  String? _selectedId;

  /// Últimos datos cargados (evita parpadeos durante recargas)
  List<HistorialEntrada>? _entradas;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<HistorialEntrada> get _todas => _entradas ?? <HistorialEntrada>[];

  /// Entradas con búsqueda y desplegables aplicados (base de los filtros de columna)
  List<HistorialEntrada> get _base => _todas.where(_filtro.matches).toList();

  List<HistorialEntrada> get _visibles => _sort.apply(_colFilters.apply(_base, historialColumns), historialColumns);

  HistorialEntrada? get _selected {
    for (final HistorialEntrada e in _todas) {
      if (e.id == _selectedId) {
        return e;
      }
    }
    return null;
  }

  void _setFiltro(HistorialFiltro f) => setState(() {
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
    _setFiltro(const HistorialFiltro());
  }

  void _refresh() => context.read<HistorialReparacionesBloc>().add(const HistorialReparacionesLoadRequested());

  void _onStateChanged(BuildContext context, HistorialReparacionesState state) {
    if (state is HistorialReparacionesLoaded) {
      setState(() => _entradas = state.entradas);
      if (state.fuentesConError.isNotEmpty) {
        showResultDialog(
          context: context,
          title: 'Historial incompleto',
          message: 'Algunas fuentes no se pudieron cargar; el historial puede estar incompleto.',
          details: 'Sin datos de: ${state.fuentesConError.join(', ')}',
          type: ResultType.warning,
        );
      }
    } else if (state is HistorialReparacionesError && _entradas != null) {
      showResultDialog(
        context: context,
        title: 'Error en el historial',
        message: 'No se pudo recargar el historial.',
        details: state.message,
        type: ResultType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HistorialReparacionesBloc, HistorialReparacionesState>(
      listener: _onStateChanged,
      builder: (BuildContext context, HistorialReparacionesState state) {
        final List<HistorialEntrada> visibles = _visibles;
        return GestionLayout(
          toolbar: TallerConsultaToolbar(
            title: 'Historial de Mantenimiento y Reparaciones',
            icon: Icons.history,
            onRefresh: _refresh,
            onPrint: visibles.isEmpty
                ? null
                : () => imprimirHistorial(visibles, subtitle: tallerRangoTexto(_filtro.rango)),
            extraActions: <GestionToolbarAction>[
              GestionToolbarAction(
                icon: Icons.build_outlined,
                label: 'Órdenes activas',
                tooltip: 'Ir a la gestión de órdenes de reparación',
                onPressed: () => context.go(_rutaOrdenes),
              ),
            ],
          ),
          filterBar: HistorialFilters(
            searchController: _searchController,
            filtro: _filtro,
            vehiculos: tallerOpcionesDe(_todas.map((HistorialEntrada e) => e.vehiculoMatricula)),
            talleres: tallerOpcionesDe(_todas.map((HistorialEntrada e) => e.taller)),
            onChanged: _setFiltro,
            columnFilters: _colFilters,
            onColumnFiltersChanged: _onColumnFiltersChanged,
            onClear: _hasFilters ? _clearFilters : null,
          ),
          content: TallerGestionGridContent<HistorialEntrada>(
            hasData: _entradas != null,
            isLoading: state is HistorialReparacionesLoading,
            errorTitle: 'Error al cargar el historial',
            errorMessage: state is HistorialReparacionesError ? state.message : null,
            columns: historialColumns,
            rows: tallerPageOf(visibles, _page, _pageSize),
            rowId: (HistorialEntrada e) => e.id,
            firstRowNumber: _page * _pageSize + 1,
            selectedId: _selectedId,
            sort: _sort,
            emptyMessage: _hasFilters
                ? 'Ninguna entrada coincide con los filtros'
                : 'Todavía no hay reparaciones, mantenimientos ni ITV realizados',
            onSelect: (HistorialEntrada e) => setState(() => _selectedId = e.id),
            onActivate: (HistorialEntrada e) => setState(() => _selectedId = e.id),
            onSort: (GestionSort s) => setState(() => _sort = s),
            onRetry: _refresh,
            filters: _colFilters,
            onFiltersChanged: _onColumnFiltersChanged,
            filterSource: _base,
          ),
          detailPanel: HistorialDetailPanel(entrada: _selected, onNavegar: (String ruta) => context.go(ruta)),
          statusBar: GestionStatusBar(
            items: resumenHistorial(_todas, visibles),
            pagination: GestionPagination(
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
