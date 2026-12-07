import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import 'incidencia/incidencia_chips.dart';
import 'notificacion_tipo_visual.dart';

/// Widget para mostrar una notificación individual
///
/// Características:
/// - Borde verde si está leída, borde rojo si no está leída
/// - Icono según tipo de notificación
/// - Swipe-to-delete (Dismissible) - se puede deshabilitar con [showSwipeActions]
/// - Tap para marcar como leída
class NotificacionCard extends StatelessWidget {
  const NotificacionCard({
    required this.notificacion,
    required this.onTap,
    this.onDelete,
    this.showSwipeActions = true,
    super.key,
  });

  final NotificacionEntity notificacion;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final bool showSwipeActions;

  @override
  Widget build(BuildContext context) {
    final Color estado = notificacion.leida ? AppColors.success : AppColors.error;
    final cardWidget = Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(
          color: estado.withValues(alpha: notificacion.leida ? 0.3 : 0.4),
          width: 2,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: estado.withValues(alpha: notificacion.leida ? 0.08 : 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _NotificationIcon(notificacion: notificacion),
                const SizedBox(width: AppSizes.spacingMedium),
                Expanded(child: _ContenidoNotificacion(notificacion: notificacion)),
              ],
            ),
          ),
        ),
      ),
    );

    // Si no se deben mostrar acciones de swipe, devolver el card directamente
    if (!showSwipeActions || onDelete == null) {
      return cardWidget;
    }

    // Envolver en Dismissible para swipe-to-delete
    return Dismissible(
      key: Key(notificacion.id),
      direction: DismissDirection.endToStart,
      background: const _DismissBackground(),
      confirmDismiss: (_) async {
        // Confirmar eliminación con diálogo profesional
        return await showProfessionalConfirmDialog(
          context,
          title: '¿Eliminar notificación?',
          message: '¿Estás seguro de que quieres eliminar esta notificación? Esta acción no se puede deshacer.',
          icon: Icons.warning_amber_rounded,
          iconColor: AppColors.warning,
          confirmLabel: 'Eliminar',
          cancelLabel: 'Cancelar',
        );
      },
      onDismissed: (_) => onDelete!(),
      child: cardWidget,
    );
  }
}

/// Título, mensaje, chips de incidencia y fecha relativa
class _ContenidoNotificacion extends StatelessWidget {
  const _ContenidoNotificacion({required this.notificacion});

  final NotificacionEntity notificacion;

  bool get _esIncidencia =>
      notificacion.tipo == NotificacionTipo.incidenciaVehiculoReportada ||
      notificacion.tipo == NotificacionTipo.incidenciaVehiculoActualizada;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                notificacion.titulo,
                style: AppTextStyles.subtitle.copyWith(
                  fontWeight: notificacion.leida ? FontWeight.normal : FontWeight.bold,
                ),
              ),
            ),
            if (!notificacion.leida)
              Semantics(
                label: 'No leída',
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSizes.spacingXSmall),
        Text(
          notificacion.mensaje,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray700),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        if (_esIncidencia) ...<Widget>[
          const SizedBox(height: AppSizes.spacingSmall),
          IncidenciaNotificacionChips(notificacion: notificacion),
        ],
        const SizedBox(height: AppSizes.spacingSmall),
        Text(
          _formatearFecha(notificacion.createdAt),
          style: AppTextStyles.caption.copyWith(color: AppColors.gray500),
        ),
      ],
    );
  }

  String _formatearFecha(DateTime fecha) {
    final diferencia = DateTime.now().difference(fecha);

    if (diferencia.inMinutes < 1) {
      return 'Ahora mismo';
    } else if (diferencia.inHours < 1) {
      return 'Hace ${diferencia.inMinutes} min';
    } else if (diferencia.inHours < 24) {
      return 'Hace ${diferencia.inHours} h';
    } else if (diferencia.inDays < 7) {
      return 'Hace ${diferencia.inDays} ${diferencia.inDays == 1 ? "día" : "días"}';
    } else {
      return DateFormat('dd/MM/yyyy HH:mm').format(fecha);
    }
  }
}

/// Icono de notificación según el tipo
class _NotificationIcon extends StatelessWidget {
  const _NotificationIcon({required this.notificacion});

  final NotificacionEntity notificacion;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = iconoYColorDeNotificacion(notificacion);

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: AppSizes.iconMedium),
    );
  }
}

/// Fondo que se muestra al hacer swipe para eliminar
class _DismissBackground extends StatelessWidget {
  const _DismissBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppSizes.paddingLarge),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.error,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      ),
      child: const Icon(Icons.delete_rounded, color: Colors.white, size: 28),
    );
  }
}
