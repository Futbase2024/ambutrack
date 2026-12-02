import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import 'notificacion_card.dart';

/// Lista de notificaciones con soporte de modo selección
class NotificacionesLista extends StatelessWidget {
  const NotificacionesLista({
    required this.notificaciones,
    required this.onTap,
    required this.onDelete,
    this.isSelectionMode = false,
    this.selectedIds = const <String>{},
    this.onToggleSelection,
    super.key,
  });

  final List<NotificacionEntity> notificaciones;
  final ValueChanged<NotificacionEntity> onTap;
  final ValueChanged<NotificacionEntity> onDelete;
  final bool isSelectionMode;
  final Set<String> selectedIds;
  final ValueChanged<String>? onToggleSelection;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      // Permite pull-to-refresh aunque la lista sea corta
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: notificaciones.length,
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      itemBuilder: (BuildContext context, int index) {
        final notificacion = notificaciones[index];

        // Modo selección
        if (isSelectionMode && onToggleSelection != null) {
          return _NotificacionSeleccionable(
            notificacion: notificacion,
            isSelected: selectedIds.contains(notificacion.id),
            onToggle: () => onToggleSelection!(notificacion.id),
          );
        }

        // Modo normal
        return NotificacionCard(
          notificacion: notificacion,
          onTap: () => onTap(notificacion),
          onDelete: () => onDelete(notificacion),
        );
      },
    );
  }
}

/// Fila con checkbox para el modo selección
class _NotificacionSeleccionable extends StatelessWidget {
  const _NotificacionSeleccionable({
    required this.notificacion,
    required this.isSelected,
    required this.onToggle,
  });

  final NotificacionEntity notificacion;
  final bool isSelected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: <Widget>[
            Checkbox(
              value: isSelected,
              onChanged: (_) => onToggle(),
            ),
            Expanded(
              child: NotificacionCard(
                notificacion: notificacion,
                onTap: onToggle,
                showSwipeActions: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
