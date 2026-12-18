import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../servicios/presentation/widgets/cambio_estado/cambio_estado_flow.dart';
import '../../../servicios/presentation/widgets/card/servicio_ruta_info.dart';

/// Botón "Confirmar recepción de N servicios" (aparece con 2 o más pendientes)
class HomeConfirmarRecepciones extends StatelessWidget {
  const HomeConfirmarRecepciones({super.key, required this.cantidad, required this.onConfirmar});

  final int cantidad;
  final VoidCallback onConfirmar;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onConfirmar,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
      ),
      icon: const Icon(Icons.done_all_rounded),
      label: Text('Confirmar recepción de $cantidad servicios'),
    );
  }
}

/// Confirma la recepción de varios servicios seguidos con el flujo normal
/// (hora real, GPS, cola sin conexión). Se detiene en el primero que falle.
class ConfirmarRecepcionesFlow {
  const ConfirmarRecepcionesFlow._();

  /// [context] debe seguir montado mientras dura (el de la lista, no el del botón)
  static Future<void> ejecutar(BuildContext context, List<TrasladoEntity> traslados) async {
    final String lista = traslados
        .map((TrasladoEntity t) =>
            '• ${ServicioRutaInfo.textoHora(t)}  ${(t.pacienteNombre ?? t.codigo ?? 'Servicio').toUpperCase()}')
        .join('\n');
    final bool? ok = await showProfessionalConfirmDialog(
      context,
      title: 'Confirmar recepción',
      message: 'Vas a confirmar la recepción de ${traslados.length} servicios:\n\n$lista',
      confirmLabel: 'Confirmar todos',
      cancelLabel: 'Cancelar',
      icon: Icons.done_all_rounded,
      iconColor: AppColors.success,
    );
    if (ok != true) return;

    int hechos = 0;
    for (final TrasladoEntity t in traslados) {
      if (!context.mounted) break;
      final bool aplicado = await CambioEstadoFlow.ejecutar(
        context,
        traslado: t,
        nuevoEstado: EstadoTraslado.recibidoConductor,
        pedirConfirmacion: false,
      );
      if (!aplicado) break;
      hechos++;
    }
    debugPrint('📥 [ConfirmarRecepciones] $hechos de ${traslados.length} confirmados');

    if (hechos == traslados.length && context.mounted) {
      await showProfessionalResultDialog(
        context,
        title: 'Recepción confirmada',
        message: 'Has confirmado la recepción de $hechos servicios.',
        icon: Icons.check_circle_outline,
        iconColor: AppColors.success,
      );
    }
  }
}
