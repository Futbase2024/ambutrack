import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/states/states.dart';
import '../bloc/notificaciones_bloc.dart';
import '../bloc/notificaciones_event.dart';
import '../bloc/notificaciones_state.dart';
import '../widgets/notificaciones_app_bar.dart';
import '../widgets/notificaciones_empty_state.dart';
import '../widgets/notificaciones_error_view.dart';
import '../widgets/notificaciones_lista.dart';
import '../widgets/notificaciones_opciones_sheet.dart';
import 'notificaciones_navegacion.dart';

/// Página de notificaciones
///
/// Muestra la lista de notificaciones del usuario con:
/// - Pull-to-refresh
/// - Marcar todas como leídas
/// - Swipe-to-delete
/// - Estado vacío
class NotificacionesPage extends StatelessWidget {
  const NotificacionesPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Se reutiliza el NotificacionesBloc que app.dart inicializa y provee.
    // getIt lo registra como factory: pedirlo aquí daría una instancia nueva sin
    // arrancar (spinner infinito). Solo si aún no existe se crea y se arranca uno.
    final NotificacionesBloc? compartido = _blocCompartido(context);
    if (compartido != null) {
      return BlocProvider<NotificacionesBloc>.value(
        value: compartido,
        child: const _NotificacionesView(),
      );
    }
    return BlocProvider<NotificacionesBloc>(
      create: (_) => getIt<NotificacionesBloc>()..add(const NotificacionesEvent.started()),
      child: const _NotificacionesView(),
    );
  }

  static NotificacionesBloc? _blocCompartido(BuildContext context) {
    try {
      return BlocProvider.of<NotificacionesBloc>(context);
    } on FlutterError {
      return null;
    }
  }
}

class _NotificacionesView extends StatefulWidget {
  const _NotificacionesView();

  @override
  State<_NotificacionesView> createState() => _NotificacionesViewState();
}

class _NotificacionesViewState extends State<_NotificacionesView> {
  bool _isSelectionMode = false;
  final Set<String> _selectedIds = <String>{};

  NotificacionesBloc get _bloc => context.read<NotificacionesBloc>();

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedIds.clear();
      }
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  /// Selecciona todo o, si ya estaba todo seleccionado, lo deselecciona
  void _toggleSelectAll() {
    _bloc.state.maybeWhen(
      loaded: (notificaciones, _, _) {
        setState(() {
          final bool todas = _selectedIds.length == notificaciones.length;
          _selectedIds.clear();
          if (!todas) _selectedIds.addAll(notificaciones.map((n) => n.id));
        });
      },
      orElse: () {},
    );
  }

  Future<void> _mostrarExito(String title, String message) async {
    if (!mounted) return;
    await showProfessionalResultDialog(
      context,
      title: title,
      message: message,
      icon: Icons.check_circle_outline,
      iconColor: AppColors.success,
    );
  }

  Future<void> _confirmarEliminarTodas() async {
    final confirmed = await showProfessionalConfirmDialog(
      context,
      title: '¿Eliminar todas las notificaciones?',
      message: 'Esta acción eliminará TODAS tus notificaciones y no se puede deshacer.',
      icon: Icons.warning_amber_rounded,
      iconColor: AppColors.warning,
      confirmLabel: 'Eliminar todas',
      cancelLabel: 'Cancelar',
    );
    if (confirmed != true || !mounted) return;

    _bloc.add(const NotificacionesEvent.eliminarTodas());
    await _mostrarExito('Notificaciones eliminadas', 'Todas las notificaciones han sido eliminadas correctamente.');
  }

  Future<void> _confirmarEliminarSeleccionadas() async {
    if (_selectedIds.isEmpty) return;

    final count = _selectedIds.length;
    final plural = count > 1;
    final confirmed = await showProfessionalConfirmDialog(
      context,
      title: '¿Eliminar notificaciones seleccionadas?',
      message: 'Se eliminarán $count notificación${plural ? 'es' : ''}. Esta acción no se puede deshacer.',
      icon: Icons.warning_amber_rounded,
      iconColor: AppColors.warning,
      confirmLabel: 'Eliminar',
      cancelLabel: 'Cancelar',
    );
    if (confirmed != true || !mounted) return;

    _bloc.add(NotificacionesEvent.eliminarSeleccionadas(_selectedIds.toList()));
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
    });
    await _mostrarExito(
      'Notificaciones eliminadas',
      '$count notificación${plural ? 'es' : ''} eliminada${plural ? 's' : ''} correctamente.',
    );
  }

  Future<void> _marcarTodasLeidas() async {
    _bloc.add(const NotificacionesEvent.marcarTodasLeidas());
    await _mostrarExito('Notificaciones marcadas', 'Todas las notificaciones han sido marcadas como leídas.');
  }

  void _mostrarMenuOpciones(int conteoNoLeidas) {
    showNotificacionesOpcionesSheet(
      context,
      conteoNoLeidas: conteoNoLeidas,
      onMarcarTodasLeidas: _marcarTodasLeidas,
      onSeleccionar: _toggleSelectionMode,
      onEliminarTodas: _confirmarEliminarTodas,
    );
  }

  void _abrirNotificacion(NotificacionEntity notificacion) {
    // Marcar como leída al hacer tap
    if (!notificacion.leida) {
      _bloc.add(NotificacionesEvent.marcarComoLeida(notificacion.id));
    }
    // Navegar según el tipo de notificación
    navegarSegunTipoNotificacion(context, notificacion);
  }

  Future<void> _eliminarNotificacion(NotificacionEntity notificacion) async {
    _bloc.add(NotificacionesEvent.eliminar(notificacion.id));
    await _mostrarExito('Notificación eliminada', 'La notificación ha sido eliminada correctamente.');
  }

  Future<void> _refrescar() async {
    _bloc.add(const NotificacionesEvent.refreshRequested());
    // Esperar un momento para que se complete la recarga
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // En modo selección, "atrás" sale de la selección en vez de cerrar la pantalla
      canPop: !_isSelectionMode,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && _isSelectionMode) _toggleSelectionMode();
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            NotificacionesAppBar(
              isSelectionMode: _isSelectionMode,
              selectedCount: _selectedIds.length,
              onCloseSelection: _toggleSelectionMode,
              onOpenOptions: _mostrarMenuOpciones,
              onToggleSelectAll: _toggleSelectAll,
              onMarcarTodasLeidas: _marcarTodasLeidas,
            ),
            Expanded(child: SafeArea(top: false, child: _CuerpoNotificaciones(vista: this))),
          ],
        ),
        floatingActionButton: _isSelectionMode && _selectedIds.isNotEmpty
            ? FloatingActionButton.extended(
                onPressed: _confirmarEliminarSeleccionadas,
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.delete_rounded),
                label: Text('Eliminar (${_selectedIds.length})'),
              )
            : null,
      ),
    );
  }
}

/// Contenido según el estado del bloc: esqueleto, vacío, lista o error
class _CuerpoNotificaciones extends StatelessWidget {
  const _CuerpoNotificaciones({required this.vista});

  final _NotificacionesViewState vista;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificacionesBloc, NotificacionesState>(
      builder: (BuildContext context, NotificacionesState state) => state.when(
        initial: () => const AppListSkeleton(),
        loading: () => const AppListSkeleton(),
        loaded: (notificaciones, conteoNoLeidas, _) => notificaciones.isEmpty
            ? const NotificacionesEmptyState()
            : RefreshIndicator(
                onRefresh: vista._refrescar,
                child: NotificacionesLista(
                  notificaciones: notificaciones,
                  isSelectionMode: vista._isSelectionMode,
                  selectedIds: vista._selectedIds,
                  onToggleSelection: vista._toggleSelection,
                  onTap: vista._abrirNotificacion,
                  onDelete: vista._eliminarNotificacion,
                  onLongPress: () => vista._mostrarMenuOpciones(conteoNoLeidas),
                ),
              ),
        error: (message, previas, _) => NotificacionesErrorView(
          message: message,
          notificacionesPrevias: previas,
          onRetry: () => vista._bloc.add(const NotificacionesEvent.loadRequested()),
          onTap: (n) => navegarSegunTipoNotificacion(context, n),
          onDelete: (n) => vista._bloc.add(NotificacionesEvent.eliminar(n.id)),
        ),
      ),
    );
  }
}
