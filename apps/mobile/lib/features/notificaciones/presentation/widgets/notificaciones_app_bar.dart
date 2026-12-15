import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../bloc/notificaciones_bloc.dart';
import '../bloc/notificaciones_state.dart';

/// Cabecera blanca de Notificaciones (rediseño Stitch)
///
/// - Modo normal: atrás, título y "Marcar todas como leídas" (si hay no leídas);
///   sin pendientes muestra el menú ⋮ con el resto de opciones.
/// - Modo selección: cerrar, "N seleccionadas" y "Seleccionar todo".
class NotificacionesAppBar extends StatelessWidget {
  const NotificacionesAppBar({
    required this.isSelectionMode,
    required this.selectedCount,
    required this.onCloseSelection,
    required this.onOpenOptions,
    required this.onToggleSelectAll,
    required this.onMarcarTodasLeidas,
    super.key,
  });

  final bool isSelectionMode;
  final int selectedCount;
  final VoidCallback onCloseSelection;

  /// Recibe el número de notificaciones no leídas
  final ValueChanged<int> onOpenOptions;
  final VoidCallback onToggleSelectAll;
  final VoidCallback onMarcarTodasLeidas;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: isSelectionMode ? onCloseSelection : () => Navigator.of(context).maybePop(),
                icon: Icon(isSelectionMode ? Icons.close_rounded : Icons.arrow_back, color: AppColors.onSurface),
                tooltip: isSelectionMode ? 'Salir de la selección' : 'Volver',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              ),
              const SizedBox(width: 4),
              Text(
                isSelectionMode ? '$selectedCount seleccionadas' : 'Notificaciones',
                maxLines: 1,
                style: AppTextStyles.title.copyWith(color: AppColors.onSurface, letterSpacing: -0.2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: isSelectionMode
                      ? _AccionTexto(
                          onPressed: onToggleSelectAll,
                          child: _TextoSeleccionarTodo(selectedCount: selectedCount),
                        )
                      : _AccionesNormales(onMarcarTodasLeidas: onMarcarTodasLeidas, onOpenOptions: onOpenOptions),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Marcar todas como leídas" si hay pendientes; si no, el menú ⋮
class _AccionesNormales extends StatelessWidget {
  const _AccionesNormales({required this.onMarcarTodasLeidas, required this.onOpenOptions});

  final VoidCallback onMarcarTodasLeidas;
  final ValueChanged<int> onOpenOptions;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificacionesBloc, NotificacionesState>(
      builder: (BuildContext context, NotificacionesState state) {
        return state.maybeWhen(
          loaded: (notificaciones, conteoNoLeidas, _) {
            if (notificaciones.isEmpty) return const SizedBox.shrink();
            if (conteoNoLeidas > 0) {
              return _AccionTexto(
                onPressed: onMarcarTodasLeidas,
                child: const Text('Marcar todas como leídas', textAlign: TextAlign.end, maxLines: 2),
              );
            }
            return IconButton(
              icon: const Icon(Icons.more_vert_rounded, color: AppColors.onSurface),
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

/// Botón de texto primario de la cabecera
class _AccionTexto extends StatelessWidget {
  const _AccionTexto({required this.onPressed, required this.child});

  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      child: child,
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
          loaded: (notificaciones, _, _) {
            final bool allSelected = selectedCount == notificaciones.length;
            return Text(allSelected ? 'Deseleccionar todo' : 'Seleccionar todo');
          },
          orElse: () => const Text('Seleccionar todo'),
        );
      },
    );
  }
}
