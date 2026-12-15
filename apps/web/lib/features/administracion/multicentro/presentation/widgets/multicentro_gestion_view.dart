import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_bloc.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_event.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_state.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/widgets/empresa_alta/empresa_alta_form_dialog.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/widgets/empresa_documentos/empresa_documentos_form_dialog.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/widgets/multicentro_columns.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/widgets/multicentro_detail_panel.dart';
import 'package:ambutrack_web/features/administracion/shared/admin_shared_widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Vista de gestión de empresas multi-tenant (edición de logo y datos para documentos)
class MulticentroGestionView extends StatefulWidget {
  const MulticentroGestionView({super.key});

  @override
  State<MulticentroGestionView> createState() => _MulticentroGestionViewState();
}

class _MulticentroGestionViewState extends State<MulticentroGestionView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  EmpresaEstadoFiltro _estado = EmpresaEstadoFiltro.todas;

  /// Filtros por columna (estilo Excel, varios valores por columna)
  GestionColumnFilters _colFilters = const GestionColumnFilters();
  GestionSort _sort = const GestionSort(columnIndex: 0);
  int _page = 0;
  int _pageSize = 25;
  String? _selectedId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasFilters => _query.isNotEmpty || _estado != EmpresaEstadoFiltro.todas || !_colFilters.isEmpty;

  void _updateFilters(VoidCallback change) => setState(() {
        change();
        _page = 0;
      });

  void _clearFilters() => _updateFilters(() {
        _searchController.clear();
        _query = '';
        _estado = EmpresaEstadoFiltro.todas;
        _colFilters = const GestionColumnFilters();
      });

  void _onColumnFiltersChanged(GestionColumnFilters f) => _updateFilters(() => _colFilters = f);

  void _refresh() => context.read<MulticentroBloc>().add(const MulticentroLoadRequested());

  Future<void> _editar(EmpresaTenantEntity empresa) {
    final MulticentroBloc bloc = context.read<MulticentroBloc>();
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => BlocProvider<MulticentroBloc>.value(
        value: bloc,
        child: EmpresaDocumentosFormDialog(empresa: empresa),
      ),
    );
  }

  /// Alta de empresa (solo superadmin; la RPC también lo valida en BD)
  Future<void> _nuevaEmpresa() {
    final MulticentroBloc bloc = context.read<MulticentroBloc>();
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => BlocProvider<MulticentroBloc>.value(
        value: bloc,
        child: const EmpresaAltaFormDialog(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MulticentroBloc, MulticentroState>(
      // Los estados de guardado son transitorios: solo los escucha el formulario
      buildWhen: (MulticentroState _, MulticentroState s) =>
          s is! MulticentroEmpresaGuardada && s is! MulticentroGuardarError && s is! MulticentroEmpresaCreada,
      builder: (BuildContext context, MulticentroState state) {
        final MulticentroLoaded? data = state is MulticentroLoaded ? state : null;
        final List<EmpresaRow> todas = data == null
            ? <EmpresaRow>[]
            : data.empresas
                .map((EmpresaTenantEntity e) => EmpresaRow(empresa: e, usuarios: data.usuariosDe(e.id).length))
                .toList();
        final List<EmpresaRow> base = filtrarEmpresas(todas, query: _query, estado: _estado);
        final List<EmpresaRow> visibles =
            _sort.apply(_colFilters.apply(base, multicentroColumns), multicentroColumns);
        final EmpresaTenantEntity? selected = _findSelected(data);
        final bool esSuperadmin = data?.esSuperadmin ?? false;

        return GestionLayout(
          toolbar: GestionToolbar(
            title: 'Multi-centro / Multi-empresa',
            icon: Icons.business_center,
            groups: <List<GestionToolbarAction>>[
              <GestionToolbarAction>[
                if (esSuperadmin)
                  GestionToolbarAction(
                    icon: Icons.add_business_outlined,
                    label: 'Nueva empresa',
                    tooltip: 'Dar de alta una empresa con sus catálogos base',
                    primary: true,
                    onPressed: _nuevaEmpresa,
                  ),
                GestionToolbarAction(
                  icon: Icons.edit_outlined,
                  label: 'Logo y datos',
                  tooltip: 'Editar el logo y los datos que aparecen en los partes diarios',
                  primary: !esSuperadmin,
                  onPressed: selected == null ? null : () => _editar(selected),
                ),
              ],
              <GestionToolbarAction>[
                GestionToolbarAction(icon: Icons.refresh, label: 'Actualizar', onPressed: _refresh),
              ],
            ],
          ),
          filterBar: MulticentroFilters(
            searchController: _searchController,
            onSearchChanged: (String v) => _updateFilters(() => _query = v),
            estado: _estado,
            onEstadoChanged: (EmpresaEstadoFiltro v) => _updateFilters(() => _estado = v),
            columnFilters: _colFilters,
            onColumnFiltersChanged: _onColumnFiltersChanged,
            onClear: _hasFilters ? _clearFilters : null,
          ),
          content: _MulticentroContent(
            state: state,
            rows: _pageOf(visibles),
            filters: _colFilters,
            onFiltersChanged: _onColumnFiltersChanged,
            filterSource: base,
            firstRowNumber: _page * _pageSize + 1,
            selectedId: _selectedId,
            sort: _sort,
            hasFilters: _hasFilters,
            onSelect: (EmpresaRow r) => setState(() => _selectedId = r.empresa.id),
            onSort: (GestionSort s) => setState(() => _sort = s),
            onRetry: _refresh,
          ),
          detailPanel: MulticentroDetailPanel(
            empresa: selected,
            usuarios: selected == null || data == null ? <UserEntity>[] : data.usuariosDe(selected.id),
          ),
          statusBar: GestionStatusBar(
            items: _resumen(data, visibles.length),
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

  EmpresaTenantEntity? _findSelected(MulticentroLoaded? data) {
    for (final EmpresaTenantEntity e in data?.empresas ?? const <EmpresaTenantEntity>[]) {
      if (e.id == _selectedId) {
        return e;
      }
    }
    return null;
  }

  List<String> _resumen(MulticentroLoaded? data, int visibles) {
    if (data == null) {
      return <String>['Cargando...'];
    }
    final int activas = data.empresas.where((EmpresaTenantEntity e) => e.activo).length;
    return <String>[
      '${data.empresas.length} empresas',
      'Activas $activas',
      'Mostrando $visibles',
      '${data.usuarios.length} usuarios',
      'Sin empresa ${data.usuariosSinEmpresa}',
    ];
  }

  List<EmpresaRow> _pageOf(List<EmpresaRow> rows) {
    final int start = (_page * _pageSize).clamp(0, rows.length);
    final int end = (start + _pageSize).clamp(0, rows.length);
    return rows.sublist(start, end);
  }
}

class _MulticentroContent extends StatelessWidget {
  const _MulticentroContent({
    required this.state,
    required this.rows,
    required this.filters,
    required this.onFiltersChanged,
    required this.filterSource,
    required this.firstRowNumber,
    required this.selectedId,
    required this.sort,
    required this.hasFilters,
    required this.onSelect,
    required this.onSort,
    required this.onRetry,
  });

  final MulticentroState state;
  final List<EmpresaRow> rows;
  final GestionColumnFilters filters;
  final ValueChanged<GestionColumnFilters> onFiltersChanged;
  final List<EmpresaRow> filterSource;
  final int firstRowNumber;
  final String? selectedId;
  final GestionSort sort;
  final bool hasFilters;
  final ValueChanged<EmpresaRow> onSelect;
  final ValueChanged<GestionSort> onSort;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final MulticentroState s = state;
    if (s is MulticentroError) {
      return AdminLoadError(title: 'Error al cargar empresas', message: s.message, onRetry: onRetry);
    }
    if (s is! MulticentroLoaded) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    return GestionGrid<EmpresaRow>(
      columns: multicentroColumns,
      rows: rows,
      filters: filters,
      onFiltersChanged: onFiltersChanged,
      filterSource: filterSource,
      rowId: (EmpresaRow r) => r.empresa.id,
      selectedId: selectedId,
      onSelect: onSelect,
      sort: sort,
      onSort: onSort,
      firstRowNumber: firstRowNumber,
      emptyMessage: hasFilters
          ? 'Ninguna empresa coincide con los filtros'
          : 'No hay empresas registradas en la tabla "empresas"',
    );
  }
}
