import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import 'traslado_formato.dart';

/// Aviso naranja: el traslado NO es de hoy
///
/// Evita que el conductor avance por error un traslado de otro día del mismo
/// paciente (misma ruta y hora parecida que el de hoy).
class AvisoTrasladoOtroDia extends StatelessWidget {
  const AvisoTrasladoOtroDia({super.key, required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.event_busy_outlined, size: 18, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Traslado del ${TrasladoFormato.fecha(traslado)} (no es de hoy)',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gray800),
            ),
          ),
        ],
      ),
    );
  }
}
