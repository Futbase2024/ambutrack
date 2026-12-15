import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Badge de notificaciones con contador
///
/// Muestra un icono de campana con un badge rojo si hay notificaciones no leídas
/// - Con notificaciones: campana blanca sobre fondo circular destacado + badge rojo
/// - Sin notificaciones: campana blanca con fondo sutil para mantener visibilidad
class NotificacionBadge extends StatelessWidget {
  const NotificacionBadge({
    required this.conteoNoLeidas,
    required this.onTap,
    super.key,
  });

  final int conteoNoLeidas;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasNotifications = conteoNoLeidas > 0;

    return IconButton(
      // Área táctil mínima accesible
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Badge(
        label: hasNotifications
            ? Text(
                conteoNoLeidas > 99 ? '99+' : '$conteoNoLeidas',
                style: AppTextStyles.overline.copyWith(
                  fontSize: 10,
                  color: Colors.white,
                  letterSpacing: 0,
                ),
              )
            : null,
        isLabelVisible: hasNotifications,
        backgroundColor: AppColors.error,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: hasNotifications
                ? Colors.white.withValues(alpha: 0.25)
                : Colors.white.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(
            hasNotifications
                ? Icons.notifications_active_rounded
                : Icons.notifications_outlined,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
      onPressed: onTap,
      tooltip: hasNotifications ? 'Notificaciones ($conteoNoLeidas sin leer)' : 'Notificaciones',
    );
  }
}
