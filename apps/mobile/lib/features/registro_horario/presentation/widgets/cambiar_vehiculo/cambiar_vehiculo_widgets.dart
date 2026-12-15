import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'vehiculo_seleccionable_tile.dart';

/// Cabecera del diálogo de cambio de vehículo
class CambiarVehiculoHeader extends StatelessWidget {
  const CambiarVehiculoHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.swap_horiz, size: AppSizes.iconMedium, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text('Cambiar Vehículo', style: AppTextStyles.title),
              const SizedBox(height: 2),
              Text(
                'Cierra turno actual y abre con nuevo vehículo',
                style: AppTextStyles.caption.copyWith(fontSize: 13, fontWeight: FontWeight.w400),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Resumen del vehículo actual (matrícula y modelo)
class VehiculoActualResumen extends StatelessWidget {
  const VehiculoActualResumen({required this.vehiculo, super.key});

  final VehiculoEntity vehiculo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.local_shipping, size: 20, color: AppColors.gray600),
          const SizedBox(width: AppSizes.spacingSmall),
          Text('Actual:', style: AppTextStyles.caption.copyWith(fontSize: 13)),
          const SizedBox(width: AppSizes.spacingXSmall),
          Text(
            vehiculo.matricula,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray900, fontWeight: FontWeight.w700),
          ),
          if (vehiculo.modelo.isNotEmpty) ...<Widget>[
            const SizedBox(width: AppSizes.spacingXSmall),
            Expanded(
              child: Text(
                '(${vehiculo.modelo})',
                style: AppTextStyles.caption.copyWith(color: AppColors.gray500, fontWeight: FontWeight.w400),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Contenido central: carga, error, vacío o lista de vehículos
class VehiculosDisponiblesContenido extends StatelessWidget {
  const VehiculosDisponiblesContenido({
    required this.isLoading,
    required this.error,
    required this.vehiculos,
    required this.seleccionadoId,
    required this.onSeleccionar,
    super.key,
  });

  final bool isLoading;

  /// Mensaje ya traducido para el usuario (ErrorMapper)
  final String? error;
  final List<VehiculoEntity> vehiculos;
  final String? seleccionadoId;
  final ValueChanged<VehiculoEntity> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return _MensajeCentrado(
        icon: Icons.error_outline,
        color: AppColors.error,
        title: 'Error al cargar vehículos',
        message: error,
      );
    }
    if (vehiculos.isEmpty) {
      return const _MensajeCentrado(
        icon: Icons.info_outline,
        color: AppColors.info,
        title: 'No hay vehículos disponibles',
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      itemCount: vehiculos.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSizes.spacingSmall),
      itemBuilder: (BuildContext context, int index) {
        final vehiculo = vehiculos[index];
        return VehiculoSeleccionableTile(
          vehiculo: vehiculo,
          isSelected: seleccionadoId == vehiculo.id,
          onTap: () => onSeleccionar(vehiculo),
        );
      },
    );
  }
}

class _MensajeCentrado extends StatelessWidget {
  const _MensajeCentrado({
    required this.icon,
    required this.color,
    required this.title,
    this.message,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: AppSizes.iconXLarge, color: color),
          const SizedBox(height: AppSizes.spacingMedium),
          Text(title, style: AppTextStyles.subtitle),
          if (message != null) ...<Widget>[
            const SizedBox(height: AppSizes.spacingSmall),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(fontSize: 13, fontWeight: FontWeight.w400),
            ),
          ],
        ],
      ),
    );
  }
}

/// Botones Cancelar / Cambiar
class CambiarVehiculoBotones extends StatelessWidget {
  const CambiarVehiculoBotones({
    required this.isChanging,
    required this.onCancelar,
    required this.onConfirmar,
    super.key,
  });

  final bool isChanging;
  final VoidCallback onCancelar;
  final VoidCallback onConfirmar;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton(
            onPressed: isChanging ? null : onCancelar,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: AppColors.gray400),
              shape: shape,
            ),
            child: const Text('Cancelar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: isChanging ? null : onConfirmar,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: shape,
            ),
            child: isChanging
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text('Cambiar'),
          ),
        ),
      ],
    );
  }
}
