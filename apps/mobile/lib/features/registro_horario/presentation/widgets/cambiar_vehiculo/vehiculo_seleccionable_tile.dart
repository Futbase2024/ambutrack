import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Fila seleccionable de un vehículo disponible
class VehiculoSeleccionableTile extends StatelessWidget {
  const VehiculoSeleccionableTile({
    required this.vehiculo,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final VehiculoEntity vehiculo;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.radiusSmall);
    return Semantics(
      selected: isSelected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.gray300,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: radius,
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.local_shipping, size: 20, color: isSelected ? AppColors.primary : AppColors.gray600),
              const SizedBox(width: 12),
              Expanded(child: _DatosVehiculo(vehiculo: vehiculo, isSelected: isSelected)),
              if (isSelected) const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _DatosVehiculo extends StatelessWidget {
  const _DatosVehiculo({required this.vehiculo, required this.isSelected});

  final VehiculoEntity vehiculo;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          vehiculo.matricula,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w700,
            color: isSelected ? AppColors.primary : AppColors.gray900,
          ),
        ),
        if (vehiculo.modelo.isNotEmpty) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            vehiculo.modelo,
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w400,
              color: isSelected ? AppColors.primary : AppColors.gray600,
            ),
          ),
        ],
      ],
    );
  }
}
