import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/notificaciones_bloc.dart';
import '../bloc/notificaciones_state.dart';

/// AppBar de la página de notificaciones (modo normal y modo selección)
class NotificacionesAppBar extends StatelessWidget implements PreferredSizeWidget {
  const NotificacionesAppBar({
    required this.isSelectionMode,
    required this.selectedCount,
    required this.onCloseSelection,
    required this.onOpenOptions,
    required this.onToggleSelectAll,
    super.key,
  });

  final bool isSelectionMode;
  final int selectedCount;
  final VoidCallback onCloseSelection;

  /// Recibe el número de notificaciones no leídas
  final ValueChanged<int> onOpenOptions;
  final VoidCallback onToggleSelectAll;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(isSelectionMode ? '$selectedCount seleccionadas' : 'Notificaciones'),
      leading: isSelectionMode
          ? IconButton(
              icon: const Icon(Icons.close_rounded),
              tooltip: 'Salir de la selección',
              onPressed: onCloseSelection,
            )
          : null,
      actions: <Widget>[
        if (!isSelectionMode)
          _BotonOpciones(onOpenOptions: onOpenOptions)
        else
          TextButton(
            onPressed: onToggleSelectAll,
            child: _TextoSeleccionarTodo(selectedCount: selectedCount),
          ),
      ],
    );
  }
}

/// Botón "más opciones": solo visible si hay notificaciones cargadas
class _BotonOpciones extends StatelessWidget {
  const _BotonOpciones({required this.onOpenOptions});

  final ValueChanged<int> onOpenOptions;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificacionesBloc, NotificacionesState>(
      builder: (BuildContext context, NotificacionesState state) {
        return state.maybeWhen(
          loaded: (notificaciones, conteoNoLeidas, _) {
            if (notificaciones.isEmpty) {
              return const SizedBox.shrink();
            }
            return IconButton(
              icon: const Icon(Icons.more_vert_rounded),
              tooltip: 'Opciones',
              onPressed: () => onOpenOptions(conteoNoLeidas),
            );
          },
          orElse: () => const SizedBox.shrink(),
        );
      },
    );
  }
}

class _TextoSeleccionarTodo extends StatelessWidget {
  const _TextoSeleccionarTodo({required this.selectedCount});

  final int selectedCount;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificacionesBloc, NotificacionesState>(
      builder: (BuildContext context, NotificacionesState state) {
        return state.maybeWhen(
          loaded: (notificaciones, _, __) {
            final allSelected = selectedCount == notificaciones.length;
            return Text(allSelected ? 'Deseleccionar todo' : 'Seleccionar todo');
          },
          orElse: () => const Text('Seleccionar todo'),
        );
      },
    );
  }
}
