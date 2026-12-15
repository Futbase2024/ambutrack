import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/services/checklist_resumen.dart';

/// Checklist del historial: fecha + estado, y tipo · autor + % OK
class ChecklistHistorialTile extends StatelessWidget {
  const ChecklistHistorialTile({super.key, required this.checklist, required this.onTap});

  final ChecklistVehiculoEntity checklist;
  final VoidCallback onTap;

  static const List<FontFeature> _tabular = <FontFeature>[FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    final bool correcto = ChecklistResumen.esCorrecto(checklist);
    final Color colorOk = correcto ? AppColors.success : AppColors.warning;

    return AppTarjeta(
      radio: 16,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  ChecklistResumen.fechaHora(checklist.fechaRealizacion),
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface, fontFeatures: _tabular),
                ),
              ),
              AppBadgeEstado(
                estilo: correcto ? AppBadgeEstilo.ok('Correcto') : AppBadgeEstilo.aviso('Con faltas'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${checklist.tipo.nombre} · ${checklist.realizadoPorNombre.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${ChecklistResumen.porcentajeOk(checklist)}% OK',
                style: AppTextStyles.subtitle.copyWith(color: colorOk, fontFeatures: _tabular),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
