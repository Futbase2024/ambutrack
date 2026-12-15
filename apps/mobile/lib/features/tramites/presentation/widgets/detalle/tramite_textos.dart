import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Comentario del responsable al resolver (caja azul suave)
class TramiteComentarioResponsable extends StatelessWidget {
  const TramiteComentarioResponsable({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Comentario de RR. HH.', style: AppTextStyles.caption.copyWith(color: AppColors.onPrimarySoft)),
          const SizedBox(height: 6),
          Text(texto, style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w400)),
        ],
      ),
    );
  }
}

/// Texto escrito por el trabajador (motivo u observaciones)
class TramiteTextoTarjeta extends StatelessWidget {
  const TramiteTextoTarjeta({super.key, required this.titulo, required this.texto});

  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(titulo, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
            const SizedBox(height: 6),
            Text(texto, style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}
