import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../domain/services/checklist_resumen.dart';

/// Cabecera fija blanca: atrás, "Detalle de checklist" y estado (cuando carga)
class DetalleChecklistCabecera extends StatelessWidget {
  const DetalleChecklistCabecera({super.key, this.checklist});

  final ChecklistVehiculoEntity? checklist;

  @override
  Widget build(BuildContext context) {
    final ChecklistVehiculoEntity? c = checklist;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                tooltip: 'Volver a Checklists',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Detalle de checklist',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.title.copyWith(color: AppColors.onSurface),
                ),
              ),
              if (c != null) ...<Widget>[
                const SizedBox(width: 8),
                AppBadgeEstado(
                  estilo: ChecklistResumen.esCorrecto(c)
                      ? AppBadgeEstilo.ok('Correcto')
                      : AppBadgeEstilo.aviso('Con faltas'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
