import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'notificacion_card.dart';
import 'notificaciones_agrupacion.dart';

/// Lista de notificaciones agrupada en Hoy / Ayer / Anteriores, con modo selección
class NotificacionesLista extends StatelessWidget {
  const NotificacionesLista({
    required this.notificaciones,
    required this.onTap,
    required this.onDelete,
    this.isSelectionMode = false,
    this.selectedIds = const <String>{},
    this.onToggleSelection,
    this.onLongPress,
    super.key,
  });

  final List<NotificacionEntity> notificaciones;
  final ValueChanged<NotificacionEntity> onTap;
  final ValueChanged<NotificacionEntity> onDelete;
  final bool isSelectionMode;
  final Set<String> selectedIds;
  final ValueChanged<String>? onToggleSelection;

  /// Pulsación larga sobre una tarjeta (abre las opciones de la lista)
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final List<GrupoNotificaciones> grupos = agruparNotificaciones(notificaciones);
    final int noLeidas = notificaciones.where((NotificacionEntity n) => !n.leida).length;

    return ListView(
      // Permite pull-to-refresh aunque la lista sea corta
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: <Widget>[
        for (int i = 0; i < grupos.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 12),
          _CabeceraSeccion(seccion: grupos[i].seccion, noLeidas: i == 0 ? noLeidas : null),
          const SizedBox(height: 8),
          for (final NotificacionEntity n in grupos[i].notificaciones)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _FilaNotificacion(lista: this, notificacion: n),
            ),
        ],
        if (!isSelectionMode) const _PieAyuda(),
      ],
    );
  }
}

/// Tarjeta en modo normal o seleccionable según el estado de la lista
class _FilaNotificacion extends StatelessWidget {
  const _FilaNotificacion({required this.lista, required this.notificacion});

  final NotificacionesLista lista;
  final NotificacionEntity notificacion;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<String>? toggle = lista.onToggleSelection;
    if (lista.isSelectionMode && toggle != null) {
      return _NotificacionSeleccionable(
        notificacion: notificacion,
        isSelected: lista.selectedIds.contains(notificacion.id),
        onToggle: () => toggle(notificacion.id),
      );
    }
    return NotificacionCard(
      notificacion: notificacion,
      onTap: () => lista.onTap(notificacion),
      onDelete: () => lista.onDelete(notificacion),
      onLongPress: lista.onLongPress,
    );
  }
}

/// "HOY" ... "3 sin leer"
class _CabeceraSeccion extends StatelessWidget {
  const _CabeceraSeccion({required this.seccion, this.noLeidas});

  final SeccionNotificaciones seccion;

  /// Solo en la primera sección; null para no mostrar contador
  final int? noLeidas;

  @override
  Widget build(BuildContext context) {
    final int? pendientes = noLeidas;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            seccion.etiqueta.toUpperCase(),
            style: AppTextStyles.caption.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceMuted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        if (pendientes != null)
          Text(
            pendientes == 0 ? 'Todo leído' : '$pendientes sin leer',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}

/// Texto de ayuda al final de la lista
class _PieAyuda extends StatelessWidget {
  const _PieAyuda();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        'Desliza una notificación hacia la izquierda para eliminarla.\n'
        'Mantén pulsada para ver más opciones.',
        textAlign: TextAlign.center,
        style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted, height: 1.5),
      ),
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
    return Row(
      children: <Widget>[
        Checkbox(
          value: isSelected,
          activeColor: AppColors.primary,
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
    );
  }
}
