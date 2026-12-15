import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/notificaciones/presentation/widgets/notificacion_tipo_config.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta de una notificación pendiente dentro del diálogo resumen.
///
/// Pulsar la tarjeta la marca como vista y navega a su pantalla (si tiene);
/// el botón "Visto" solo la marca como vista.
class NotificacionPendienteCard extends StatelessWidget {
  const NotificacionPendienteCard({
    required this.notificacion,
    required this.onVisto,
    required this.onAbrir,
    super.key,
  });

  final NotificacionEntity notificacion;
  final VoidCallback onVisto;
  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context) {
    final NotificacionTipoConfig config = getNotificacionTipoConfig(notificacion.tipo);
    final BorderRadius radius = BorderRadius.circular(AppSizes.radiusMedium);

    return Material(
      color: Colors.white,
      borderRadius: radius,
      child: InkWell(
        onTap: onAbrir,
        borderRadius: radius,
        hoverColor: config.color.withValues(alpha: 0.04),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: config.color.withValues(alpha: 0.3)),
          ),
          child: Stack(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(left: 5),
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.padding),
                  child: _CardContenido(
                    notificacion: notificacion,
                    config: config,
                    onVisto: onVisto,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: config.color,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(AppSizes.radiusMedium),
                      bottomLeft: Radius.circular(AppSizes.radiusMedium),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cabecera de tipo, título, mensaje y acciones
class _CardContenido extends StatelessWidget {
  const _CardContenido({required this.notificacion, required this.config, required this.onVisto});

  final NotificacionEntity notificacion;
  final NotificacionTipoConfig config;
  final VoidCallback onVisto;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(AppSizes.spacingSmall),
              decoration: BoxDecoration(
                color: config.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
              ),
              child: Icon(config.icon, size: AppSizes.iconMedium, color: config.color),
            ),
            const SizedBox(width: AppSizes.spacingSmall),
            Flexible(
              child: Text(
                config.label,
                style: GoogleFonts.inter(
                  fontSize: AppSizes.fontXs,
                  fontWeight: FontWeight.w600,
                  color: config.color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.spacingSmall),
        Text(
          notificacion.titulo,
          style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.gray900),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (notificacion.mensaje.isNotEmpty) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            notificacion.mensaje,
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray600),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: AppSizes.spacing),
        Row(
          children: <Widget>[
            _VistoButton(onPressed: onVisto),
            const Spacer(),
            if (config.routeName != null) _VerIndicador(color: config.color),
          ],
        ),
      ],
    );
  }
}

/// Botón "Visto": marca la notificación como leída sin navegar
class _VistoButton extends StatelessWidget {
  const _VistoButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.warning,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.spacingSmall, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          side: BorderSide(color: AppColors.warning.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.done, size: 15),
          const SizedBox(width: AppSizes.spacingXs),
          Text('Visto', style: GoogleFonts.inter(fontSize: AppSizes.fontXs, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Indica que la tarjeta lleva a una pantalla
class _VerIndicador extends StatelessWidget {
  const _VerIndicador({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          'Ver',
          style: GoogleFonts.inter(fontSize: AppSizes.fontXs, fontWeight: FontWeight.w600, color: color),
        ),
        Icon(Icons.chevron_right, size: 18, color: color),
      ],
    );
  }
}
