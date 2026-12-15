import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Muestra el menú de opciones de notificaciones con diseño profesional
Future<void> showNotificacionesOpcionesSheet(
  BuildContext context, {
  required int conteoNoLeidas,
  required VoidCallback onMarcarTodasLeidas,
  required VoidCallback onSeleccionar,
  required VoidCallback onEliminarTodas,
}) {
  return showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (BuildContext sheetContext) {
      // Cierra el sheet y después ejecuta la acción
      VoidCallback cerrarY(VoidCallback accion) => () {
            Navigator.pop(sheetContext);
            accion();
          };
      return NotificacionesOpcionesSheet(
        conteoNoLeidas: conteoNoLeidas,
        onMarcarTodasLeidas: cerrarY(onMarcarTodasLeidas),
        onSeleccionar: cerrarY(onSeleccionar),
        onEliminarTodas: cerrarY(onEliminarTodas),
      );
    },
  );
}

/// Contenido del sheet de opciones
class NotificacionesOpcionesSheet extends StatelessWidget {
  const NotificacionesOpcionesSheet({
    required this.conteoNoLeidas,
    required this.onMarcarTodasLeidas,
    required this.onSeleccionar,
    required this.onEliminarTodas,
    super.key,
  });

  final int conteoNoLeidas;
  final VoidCallback onMarcarTodasLeidas;
  final VoidCallback onSeleccionar;
  final VoidCallback onEliminarTodas;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const _HandleBar(),
          const _CabeceraOpciones(),
          const Divider(height: 1),
          if (conteoNoLeidas > 0)
            _OpcionTile(
              icon: Icons.done_all_rounded,
              color: AppColors.success,
              title: 'Marcar todas como leídas',
              subtitle: '$conteoNoLeidas notificaciones sin leer',
              onTap: onMarcarTodasLeidas,
            ),
          _OpcionTile(
            icon: Icons.checklist_rounded,
            color: AppColors.info,
            title: 'Seleccionar',
            subtitle: 'Seleccionar múltiples notificaciones',
            onTap: onSeleccionar,
          ),
          _OpcionTile(
            icon: Icons.delete_sweep_rounded,
            color: AppColors.error,
            title: 'Eliminar todas',
            subtitle: 'Eliminar todas las notificaciones',
            onTap: onEliminarTodas,
            destacarTitulo: true,
          ),
          const SizedBox(height: AppSizes.spacingSmall),
        ],
      ),
    );
  }
}

class _HandleBar extends StatelessWidget {
  const _HandleBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12, bottom: 8),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.gray300,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _CabeceraOpciones extends StatelessWidget {
  const _CabeceraOpciones();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: <Widget>[
          const Icon(Icons.tune_rounded, color: AppColors.primary, size: AppSizes.iconMedium),
          const SizedBox(width: 12),
          Text('Opciones', style: AppTextStyles.title.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _OpcionTile extends StatelessWidget {
  const _OpcionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destacarTitulo = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destacarTitulo;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 56,
      leading: Container(
        padding: const EdgeInsets.all(AppSizes.paddingSmall),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: destacarTitulo ? AppTextStyles.subtitle.copyWith(color: color, fontWeight: FontWeight.w500) : null,
      ),
      subtitle: Text(subtitle),
      onTap: onTap,
    );
  }
}
