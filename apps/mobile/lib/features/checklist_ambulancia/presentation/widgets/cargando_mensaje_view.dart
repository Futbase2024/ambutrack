import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Indicador de carga con mensaje (p. ej. "Buscando vehículo asignado...")
///
/// Se usa también en procesos con mensaje ("Guardando checklist...").
class CargandoMensajeView extends StatelessWidget {
  const CargandoMensajeView({
    super.key,
    this.mensaje = 'Buscando vehículo asignado...',
  });

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingLarge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppSizes.spacingMedium),
            Text(mensaje, style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
