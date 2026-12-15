import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../caducidades_dialogos.dart';

/// Dock inferior fijo del detalle
///
/// - "Marcar como repuesto": abre la edición para registrar el material nuevo
///   (fecha, lote y cantidad).
/// - "Avisar a almacén": solicitud de reposición.
class DetalleDock extends StatelessWidget {
  const DetalleDock({super.key, required this.item, required this.vehiculoId});

  final StockVehiculoEntity item;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    final TextStyle texto = AppTextStyles.subtitle.copyWith(fontSize: 16);
    const Size minimo = Size.fromHeight(48);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ElevatedButton.icon(
                onPressed: () => mostrarDialogoEditarCaducidad(context, item: item),
                icon: const Icon(Icons.check_circle_outline, size: 20),
                label: Text('Marcar como repuesto', style: texto),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: minimo,
                  shape: forma,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => mostrarDialogoSolicitudReposicion(context, item: item, vehiculoId: vehiculoId),
                icon: const Icon(Icons.warehouse_outlined, size: 20, color: AppColors.primary),
                label: Text('Avisar a almacén', style: texto.copyWith(color: AppColors.onSurface)),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  minimumSize: minimo,
                  side: const BorderSide(color: AppColors.outline),
                  shape: forma,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
