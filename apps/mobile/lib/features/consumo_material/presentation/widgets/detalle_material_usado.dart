import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../servicios/presentation/widgets/detalle/detalle_seccion.dart';

/// Acceso a "Material usado" desde el detalle del traslado (solo si tiene vehículo)
class DetalleMaterialUsado extends StatelessWidget {
  const DetalleMaterialUsado({super.key, required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    if (traslado.idVehiculo == null) {
      return const SizedBox.shrink();
    }
    return DetalleSeccion(
      icon: Icons.medical_services_outlined,
      titulo: 'Material usado',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Marca el material de la ambulancia que has gastado en este servicio. Se descuenta del vehículo y, '
            'si quieres, se pide a farmacia.',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.push('/servicios/${traslado.id}/material', extra: traslado),
            icon: const Icon(Icons.add_shopping_cart_outlined),
            label: const Text('Registrar material usado'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }
}
