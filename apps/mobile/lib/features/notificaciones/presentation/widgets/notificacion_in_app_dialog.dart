import 'package:material_ui/material_ui.dart';
import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogo_base_stitch.dart';
import 'notificacion_tipo_visual.dart';

/// Diálogo de notificación in-app que aparece en medio de la pantalla
///
/// Se muestra cuando la app está en primer plano (abierta)
/// Diseño profesional con icono, título, mensaje y botones de acción
class NotificacionInAppDialog extends StatelessWidget {
  const NotificacionInAppDialog({
    required this.notificacion,
    required this.onAbrirNotificaciones,
    super.key,
  });

  final NotificacionEntity notificacion;
  final VoidCallback onAbrirNotificaciones;

  @override
  Widget build(BuildContext context) {
    // Mensajes de tráfico: icono y color según prioridad (normal/importante/urgente)
    final PrioridadMensajeTrafico? prioridad = PrioridadMensajeTrafico.de(notificacion);
    final _NotificationConfig config = prioridad != null
        ? _NotificationConfig(icon: prioridad.icono, color: prioridad.color)
        : _getNotificationConfig(notificacion.tipo);

    return DialogoBaseStitch(
      icon: config.icon,
      iconColor: config.color,
      shadowColor: config.color,
      title: notificacion.titulo,
      message: notificacion.mensaje,
      messageMaxLines: 5,
      actions: <Widget>[
        BotonDialogoSecundario(
          label: 'Cerrar',
          onPressed: () => Navigator.of(context).pop(),
        ),
        BotonDialogoPrincipal(
          label: 'Ver',
          color: config.color,
          onPressed: () {
            Navigator.of(context).pop();
            onAbrirNotificaciones();
          },
        ),
      ],
    );
  }

  /// Obtiene la configuración visual según el tipo de notificación
  _NotificationConfig _getNotificationConfig(NotificacionTipo tipo) {
    switch (tipo) {
      case NotificacionTipo.alerta:
        return const _NotificationConfig(
          icon: Icons.warning_rounded,
          color: AppColors.error,
        );

      case NotificacionTipo.trasladoAsignado:
        return const _NotificationConfig(
          icon: Icons.airport_shuttle_rounded,
          color: AppColors.primary,
        );

      case NotificacionTipo.trasladoDesadjudicado:
        return const _NotificationConfig(
          icon: Icons.cancel_rounded,
          color: AppColors.primary, // ✅ Azul (era warning/naranja)
        );

      case NotificacionTipo.trasladoIniciado:
        return const _NotificationConfig(
          icon: Icons.play_circle_rounded,
          color: AppColors.primary, // ✅ Azul (era success/verde)
        );

      case NotificacionTipo.trasladoFinalizado:
        return const _NotificationConfig(
          icon: Icons.check_circle_rounded,
          color: AppColors.primary, // ✅ Azul (era success/verde)
        );

      case NotificacionTipo.trasladoCancelado:
        return const _NotificationConfig(
          icon: Icons.cancel_rounded,
          color: AppColors.primary, // ✅ Azul (era error/rojo)
        );

      case NotificacionTipo.alertaCaducidad:
        return const _NotificationConfig(
          icon: Icons.warning_amber_rounded,
          color: AppColors.warning,
        );

      default:
        return const _NotificationConfig(
          icon: Icons.notifications_rounded,
          color: AppColors.primary, // ✅ Azul (era info)
        );
    }
  }
}

/// Configuración visual de la notificación
class _NotificationConfig {
  const _NotificationConfig({
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;
}
