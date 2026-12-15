import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';

/// Elemento con incidencia resaltado: rojo si está dañado, ámbar si falta
class ChecklistIncidenciaTile extends StatelessWidget {
  const ChecklistIncidenciaTile({super.key, required this.item});

  final ItemChecklistEntity item;

  @override
  Widget build(BuildContext context) {
    final bool danado = item.resultado == ResultadoItem.danado;
    final String? observaciones = item.observaciones;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (danado ? AppColors.error : AppColors.warning).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: (danado ? AppColors.emergency : AppColors.warning).withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(item.itemNombre, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
              ),
              const SizedBox(width: 8),
              AppBadgeEstado(
                estilo: danado ? AppBadgeEstilo.error(item.resultado.nombre) : AppBadgeEstilo.aviso(item.resultado.nombre),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(item.categoria.nombre, style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
          if (observaciones != null && observaciones.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              observaciones.trim(),
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurface),
            ),
          ],
        ],
      ),
    );
  }
}
