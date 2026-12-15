import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/states/states.dart';
import 'notificaciones_lista.dart';

/// Vista de error de notificaciones
///
/// Si hay datos previos los muestra con un aviso superior; si no, un estado de error completo.
class NotificacionesErrorView extends StatelessWidget {
  const NotificacionesErrorView({
    required this.message,
    required this.notificacionesPrevias,
    required this.onRetry,
    required this.onTap,
    required this.onDelete,
    super.key,
  });

  /// Mensaje técnico del BLoC: nunca se muestra tal cual, se traduce con [ErrorMapper]
  final String message;
  final List<NotificacionEntity>? notificacionesPrevias;
  final VoidCallback onRetry;
  final ValueChanged<NotificacionEntity> onTap;
  final ValueChanged<NotificacionEntity> onDelete;

  @override
  Widget build(BuildContext context) {
    final previas = notificacionesPrevias;
    if (previas == null || previas.isEmpty) {
      return AppErrorState(
        title: 'Error al cargar notificaciones',
        message: ErrorMapper.mensaje(message, accion: 'cargar las notificaciones'),
        onRetry: onRetry,
      );
    }

    return Column(
      children: <Widget>[
        _BannerError(onRetry: onRetry),
        Expanded(
          child: NotificacionesLista(
            notificaciones: previas,
            onTap: onTap,
            onDelete: onDelete,
          ),
        ),
      ],
    );
  }
}

/// Aviso superior cuando falla la recarga pero hay datos previos
class _BannerError extends StatelessWidget {
  const _BannerError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      color: AppColors.error.withValues(alpha: 0.1),
      child: Row(
        children: <Widget>[
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Error al cargar notificaciones',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}
