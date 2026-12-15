import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Botón grande a todo el ancho con icono (Solicitar vacaciones / ausencia)
class TramiteBotonGrande extends StatelessWidget {
  const TramiteBotonGrande({
    super.key,
    required this.texto,
    required this.icono,
    required this.color,
    required this.onPressed,
  });

  final String texto;
  final IconData icono;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icono, size: 20),
        label: Text(texto, style: AppTextStyles.button),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: color.withValues(alpha: 0.6),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

/// Acceso a "Mis trámites" con el número de solicitudes pendientes
class MisTramitesAcceso extends StatelessWidget {
  const MisTramitesAcceso({super.key, required this.pendientes, required this.onTap});

  final int pendientes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.folder_open_outlined, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Mis trámites', style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
                const SizedBox(height: 2),
                Text(
                  'Consultar estado e historial',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          if (pendientes > 0) ...<Widget>[
            Semantics(
              label: '$pendientes pendientes',
              child: AppBadgeEstado(estilo: AppBadgeEstilo.aviso('$pendientes')),
            ),
            const SizedBox(width: 4),
          ],
          const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
        ],
      ),
    );
  }
}
