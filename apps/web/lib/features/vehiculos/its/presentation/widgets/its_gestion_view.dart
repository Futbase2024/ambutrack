import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_flota_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_flota_state.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_acciones.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_detail_panel.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_gestion_bars.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_gestion_columns.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_presentacion.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Pantalla de ITS: estado de la flota con layout de programa de gestión
class ItsGestionView extends StatefulWidget {
  const ItsGestionView({super.key});

  @override
  State<ItsGestionView> createState() => _ItsGestionViewState();
}

class _ItsGestionViewState extends State<ItsGestionView> {
  final TextEditingController _searchController = TextEditingController();
  final bool _puedeEscribir = ItsPresentacion.puedeEscribir();
  String _query = '';
  ItsEstado? _estado;
  GestionColumnFilters _colFilters = const GestionColumnFilters();
  GestionSort _sort = const GestionSort(columnIndex: 2);
  int _page = 0;
  int _pageSize = 25;
  String? _selectedId;

  late final List<GestionColumn<ItsEstadoVehiculoEntity>> _columns = itsGestionColumns(
    ItsFilaAcciones(onHistorial: _historial, onRegistrar: _puedeEscribir ? _registrar : null),
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasFilters => _query.isNotEmpty || _estado != null || !_colFilters.isEmpty;

  void _updateFilters(VoidCallback change) => setState(() {
        change();
        _page = 0;
      });

  void _clearFilters() => _updateFilters(() {
        _searchController.clear();
        _query = '';
        _estado = null;
        _colFilters = const GestionColumnFilters();
      });

  void _select(ItsEstadoVehiculoEntity e) => setState(() => _selectedId = e.vehiculoId);

  void _setSort(GestionSort o) => setState(() => _sort = o);

  void _setPage(int p) => setState(() => _page = p);

  void _refresh() => unawaited(context.read<ItsFlotaCubit>().cargar());

  Future<void> _registrar(ItsEstadoVehiculoEntity e) async {
    if (await ItsAcciones.formulario(context, ItsVehiculoRef.desde(e)) && mounted) {
      _refresh();
    }
  }

  Future<void> _historial(ItsEstadoVehiculoEntity e) async {
    if (await ItsAcciones.historial(context, ItsVehiculoRef.desde(e)) && mounted) {
      _refresh();
    }
  }

  ItsEstadoVehiculoEntity? _seleccionado(List<ItsEstadoVehiculoEntity> todos) =>
      todos.where((ItsEstadoVehiculoEntity e) => e.vehiculoId == _selectedId).firstOrNull;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ItsFlotaCubit, ItsFlotaState>(
      builder: (BuildContext context, ItsFlotaState state) {
        final List<ItsEstadoVehiculoEntity> todos = state.flota;
        final List<ItsEstadoVehiculoEntity> base = filtrarIts(todos, query: _query, estado: _estado);
        final List<ItsEstadoVehiculoEntity> visibles = _sort.apply(_colFilters.apply(base, _columns), _columns);
        final ItsEstadoVehiculoEntity? sel = _seleccionado(todos);
        return GestionLayout(
          toolbar: ItsGestionToolbar(
            onRegistrar: sel != null && _puedeEscribir ? () => _registrar(sel) : null,
            onHistorial: sel == null ? null : () => _historial(sel),
            onRefresh: _refresh,
            onPrint: visibles.isEmpty ? null : () => imprimirIts(visibles),
          ),
          filterBar: _ItsFiltros(estado: this, todos: todos),
          content: FlotaGridArea(
            hasData: state.tieneDatos,
            loading: state.carga == ItsFlotaCarga.cargando,
            errorMessage: state.error,
            errorTitle: 'Error al cargar la ITS de la flota',
            onRetry: _refresh,
            child: _ItsGrid(estado: this, visibles: visibles, base: base),
          ),
          detailPanel: ItsDetailPanel(
            item: sel,
            onHistorial: () => _historial(sel!),
            onRegistrar: _puedeEscribir ? () => _registrar(sel!) : null,
          ),
          statusBar: _ItsBarraEstado(estado: this, todos: todos, filtrados: visibles.length),
        );
      },
    );
  }
}

/// Rejilla (lee el estado de la vista)
class _ItsGrid extends StatelessWidget {
  const _ItsGrid({required this.estado, required this.visibles, required this.base});

  final _ItsGestionViewState estado;
  final List<ItsEstadoVehiculoEntity> visibles;

  /// Lista antes de los filtros de columna (valores posibles de esos filtros)
  final List<ItsEstadoVehiculoEntity> base;

  @override
  Widget build(BuildContext context) {
    final _ItsGestionViewState s = estado;
    return GestionGrid<ItsEstadoVehiculoEntity>(
      columns: s._columns,
      rows: flotaPageOf(visibles, s._page, s._pageSize),
      rowId: (ItsEstadoVehiculoEntity e) => e.vehiculoId,
      selectedId: s._selectedId,
      onSelect: s._select,
      onActivate: s._historial,
      sort: s._sort,
      onSort: s._setSort,
      firstRowNumber: s._page * s._pageSize + 1,
      rowAccent: (ItsEstadoVehiculoEntity e) => e.estado.bloqueaAsignacion ? AppColors.error : null,
      emptyMessage: s._hasFilters ? 'Ningún vehículo coincide con los filtros' : 'No hay vehículos en la flota',
      filters: s._colFilters,
      onFiltersChanged: (GestionColumnFilters f) => s._updateFilters(() => s._colFilters = f),
      filterSource: base,
    );
  }
}

/// Barra de filtros (lee el estado de la vista)
class _ItsFiltros extends StatelessWidget {
  const _ItsFiltros({required this.estado, required this.todos});

  final _ItsGestionViewState estado;
  final List<ItsEstadoVehiculoEntity> todos;

  @override
  Widget build(BuildContext context) {
    final _ItsGestionViewState s = estado;
    return ItsGestionFilters(
      searchController: s._searchController,
      onSearchChanged: (String v) => s._updateFilters(() => s._query = v),
      estado: s._estado,
      onEstadoChanged: (ItsEstado? v) => s._updateFilters(() => s._estado = v),
      contadores: contarIts(todos),
      columns: s._columns,
      columnFilters: s._colFilters,
      onColumnFiltersChanged: (GestionColumnFilters f) => s._updateFilters(() => s._colFilters = f),
      onClear: s._hasFilters ? s._clearFilters : null,
    );
  }
}

/// Barra de estado con el resumen por estado y la paginación
class _ItsBarraEstado extends StatelessWidget {
  const _ItsBarraEstado({required this.estado, required this.todos, required this.filtrados});

  final _ItsGestionViewState estado;
  final List<ItsEstadoVehiculoEntity> todos;
  final int filtrados;

  @override
  Widget build(BuildContext context) {
    final _ItsGestionViewState s = estado;
    return GestionStatusBar(
      items: resumenIts(todos, filtrados),
      pagination: GestionPagination(
        page: s._page,
        pageSize: s._pageSize,
        totalItems: filtrados,
        onPageChanged: s._setPage,
        onPageSizeChanged: (int v) => s._updateFilters(() => s._pageSize = v),
      ),
    );
  }
}
