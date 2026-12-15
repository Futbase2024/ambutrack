import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/proveedor_taller_repository.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_taller_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_taller_event.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_taller_state.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/catalogo_repuestos/repuesto_taller_bars.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/catalogo_repuestos/repuesto_taller_columns.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/catalogo_repuestos/repuesto_taller_detail_panel.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/catalogo_repuestos/repuesto_taller_form_dialog.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/catalogo_repuestos/repuesto_taller_grid.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Catálogo de repuestos del taller con layout de programa de gestión
class RepuestoTallerGestionView extends StatefulWidget {
  const RepuestoTallerGestionView({super.key});

  @override
  State<RepuestoTallerGestionView> createState() => _RepuestoTallerGestionViewState();
}

class _RepuestoTallerGestionViewState extends State<RepuestoTallerGestionView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  FamiliaRepuesto? _familia;
  RepuestoStockFiltro _stock = RepuestoStockFiltro.todos;
  GestionColumnFilters _colFilters = const GestionColumnFilters();
  GestionSort _sort = const GestionSort(columnIndex: 1);
  int _page = 0;
  int _pageSize = 25;
  String? _selectedId;
  String? _deletingNombre;
  List<RepuestoTallerEntity>? _repuestos;
  List<ProveedorTallerEntity> _proveedores = <ProveedorTallerEntity>[];

  @override
  void initState() {
    super.initState();
    unawaited(_loadProveedores());
  }

  Future<void> _loadProveedores() async {
    final List<ProveedorTallerEntity> proveedores = (await getIt<ProveedorTallerRepository>().getAll()).fold(
      (Exception _) => <ProveedorTallerEntity>[],
      (List<ProveedorTallerEntity> p) => p,
    );
    if (mounted) {
      setState(() => _proveedores = proveedores);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasFilters =>
      _query.isNotEmpty || _familia != null || _stock != RepuestoStockFiltro.todos || !_colFilters.isEmpty;

  RepuestoTallerEntity? get _selected {
    for (final RepuestoTallerEntity r in _repuestos ?? const <RepuestoTallerEntity>[]) {
      if (r.id == _selectedId) {
        return r;
      }
    }
    return null;
  }

  List<RepuestoTallerEntity> get _base =>
      filtrarRepuestos(_repuestos ?? <RepuestoTallerEntity>[], query: _query, familia: _familia, stock: _stock);

  List<RepuestoTallerEntity> get _visibles =>
      _sort.apply(_colFilters.apply(_base, repuestoTallerColumns), repuestoTallerColumns);

  Map<String, String> get _nombresProveedor => <String, String>{
        for (final ProveedorTallerEntity p in _proveedores) p.id: p.nombre,
      };

  void _updateFilters(VoidCallback change) => setState(() {
        change();
        _page = 0;
      });

  void _clearFilters() => _updateFilters(() {
        _searchController.clear();
        _query = '';
        _familia = null;
        _stock = RepuestoStockFiltro.todos;
        _colFilters = const GestionColumnFilters();
      });

  void _refresh() => context.read<RepuestoTallerBloc>().add(const RepuestoTallerLoadRequested());

  Future<void> _openForm([RepuestoTallerEntity? repuesto]) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => BlocProvider<RepuestoTallerBloc>.value(
        value: context.read<RepuestoTallerBloc>(),
        child: RepuestoTallerFormDialog(repuesto: repuesto, proveedores: _proveedores),
      ),
    );
  }

  Future<void> _confirmDelete(RepuestoTallerEntity r) async {
    final bool? confirmed = await showConfirmationDialog(
      context: context,
      title: 'Eliminar repuesto',
      message: 'Esta acción es permanente y no se puede deshacer.',
      itemDetails: <String, String>{
        'Nombre': r.nombre,
        'Código': GestionFormatters.texto(r.codigo),
        'Stock': '${r.stockActual}',
      },
      warningMessage: 'Las órdenes que lo usaban conservan su descripción, pero pierden el enlace al catálogo.',
    );
    if (confirmed == true && mounted) {
      setState(() {
        _selectedId = null;
        _deletingNombre = r.nombre;
      });
      context.read<RepuestoTallerBloc>().add(RepuestoTallerDeleteRequested(id: r.id));
    }
  }

  void _onStateChanged(BuildContext context, RepuestoTallerState state) {
    if (state is RepuestoTallerLoaded) {
      final String? eliminado = _deletingNombre;
      setState(() {
        _repuestos = state.repuestos;
        _deletingNombre = null;
      });
      if (eliminado != null) {
        GestionFeedback.eliminado(context, entidad: 'Repuesto', nombre: eliminado);
      }
    } else if (state is RepuestoTallerError && _repuestos != null) {
      _deletingNombre = null;
      showResultDialog(
        context: context,
        title: 'Error en repuestos',
        message: 'No se pudo completar la operación.',
        details: state.message,
        type: ResultType.error,
      );
    }
  }

  List<RepuestoTallerEntity> _pageOf(List<RepuestoTallerEntity> rows) {
    final int start = (_page * _pageSize).clamp(0, rows.length);
    final int end = (start + _pageSize).clamp(0, rows.length);
    return rows.sublist(start, end);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RepuestoTallerBloc, RepuestoTallerState>(
      listener: _onStateChanged,
      builder: (BuildContext context, RepuestoTallerState state) {
        final List<RepuestoTallerEntity> visibles = _visibles;
        final RepuestoTallerEntity? selected = _selected;
        return GestionLayout(
          toolbar: RepuestoTallerToolbar(
            hasSelection: selected != null,
            onNew: _openForm,
            onEdit: () => _openForm(selected),
            onDelete: () => _confirmDelete(selected!),
            onRefresh: _refresh,
            onPrint: visibles.isEmpty ? null : () => imprimirRepuestos(visibles),
          ),
          filterBar: RepuestoTallerFilters(
            searchController: _searchController,
            onSearchChanged: (String v) => _updateFilters(() => _query = v),
            familia: _familia,
            onFamiliaChanged: (FamiliaRepuesto? v) => _updateFilters(() => _familia = v),
            stock: _stock,
            onStockChanged: (RepuestoStockFiltro v) => _updateFilters(() => _stock = v),
            columnFilters: _colFilters,
            onColumnFiltersChanged: (GestionColumnFilters f) => _updateFilters(() => _colFilters = f),
            onClear: _hasFilters ? _clearFilters : null,
          ),
          content: RepuestoTallerGrid(
            state: state,
            hasData: _repuestos != null,
            rows: _pageOf(visibles),
            firstRowNumber: _page * _pageSize + 1,
            selectedId: _selectedId,
            sort: _sort,
            hasFilters: _hasFilters,
            onSelect: (RepuestoTallerEntity r) => setState(() => _selectedId = r.id),
            onActivate: _openForm,
            onSort: (GestionSort s) => setState(() => _sort = s),
            onRetry: _refresh,
            filters: _colFilters,
            onFiltersChanged: (GestionColumnFilters f) => _updateFilters(() => _colFilters = f),
            filterSource: _base,
          ),
          detailPanel: RepuestoTallerDetailPanel(
            repuesto: selected,
            proveedores: _nombresProveedor,
            onEdit: () => _openForm(selected),
            onDelete: () => _confirmDelete(selected!),
          ),
          statusBar: GestionStatusBar(
            items: resumenRepuestos(_repuestos ?? <RepuestoTallerEntity>[], visibles.length),
            pagination: GestionPagination(
              page: _page,
              pageSize: _pageSize,
              totalItems: visibles.length,
              onPageChanged: (int p) => setState(() => _page = p),
              onPageSizeChanged: (int s) => _updateFilters(() => _pageSize = s),
            ),
          ),
        );
      },
    );
  }
}
