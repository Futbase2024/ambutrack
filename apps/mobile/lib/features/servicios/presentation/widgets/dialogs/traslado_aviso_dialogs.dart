import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'traslado_resumen.dart';

/// Diálogo: me han asignado (o reasignado) un traslado
Future<void> mostrarTrasladoAsignadoDialog(
  BuildContext context, {
  required TrasladoEntity traslado,
  required bool esReasignacion,
}) {
  return mostrarResumenAsignadoDialog(
    context,
    resumen: TrasladoResumen.deTraslado(traslado),
    esReasignacion: esReasignacion,
  );
}

/// Diálogo: coordinación me ha quitado un traslado
Future<void> mostrarTrasladoDesasignadoDialog(
  BuildContext context, {
  required TrasladoEntity traslado,
  VoidCallback? alCerrar,
}) {
  return mostrarResumenDesasignadoDialog(context, resumen: TrasladoResumen.deTraslado(traslado), alCerrar: alCerrar);
}

/// Asignado (verde) a partir de un [TrasladoResumen] (traslado o notificación)
Future<void> mostrarResumenAsignadoDialog(
  BuildContext context, {
  required TrasladoResumen resumen,
  required bool esReasignacion,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => _TrasladoAvisoDialog(
      resumen: resumen,
      icon: Icons.check_circle_outline,
      color: AppColors.success,
      title: esReasignacion ? 'Traslado reasignado' : 'Nuevo traslado asignado',
      buttonLabel: 'Aceptar',
      buttonColor: AppColors.primary,
      onPressed: () => Navigator.of(dialogContext).pop(),
    ),
  );
}

/// Desasignado (naranja) a partir de un [TrasladoResumen] (traslado o notificación)
Future<void> mostrarResumenDesasignadoDialog(
  BuildContext context, {
  required TrasladoResumen resumen,
  VoidCallback? alCerrar,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => _TrasladoAvisoDialog(
      resumen: resumen,
      icon: Icons.warning_amber_rounded,
      color: AppColors.warning,
      title: 'Traslado desasignado',
      message: 'Coordinación te ha desasignado este traslado.',
      buttonLabel: 'Entendido',
      buttonColor: AppColors.warning,
      onPressed: () {
        Navigator.of(dialogContext).pop();
        alCerrar?.call();
      },
    ),
  );
}

/// Diálogo: el traslado abierto se ha anulado, cancelado o eliminado
Future<void> mostrarTrasladoNoDisponibleDialog(
  BuildContext context, {
  TrasladoEntity? traslado,
  EstadoTraslado? estado,
  VoidCallback? alCerrar,
}) {
  final String titulo = estado == null ? 'Traslado no disponible' : 'Traslado ${estado.label.toLowerCase()}';
  final String mensaje = estado == null
      ? 'Este traslado se ha eliminado o ya no está asignado a ti.'
      : 'Coordinación ha marcado este traslado como "${estado.label}". Ya no tienes que realizarlo.';
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => _TrasladoAvisoDialog(
      resumen: traslado == null ? null : TrasladoResumen.deTraslado(traslado),
      icon: Icons.warning_amber_rounded,
      color: AppColors.warning,
      title: titulo,
      message: mensaje,
      buttonLabel: 'Entendido',
      buttonColor: AppColors.warning,
      onPressed: () {
        Navigator.of(dialogContext).pop();
        alCerrar?.call();
      },
    ),
  );
}

class _TrasladoAvisoDialog extends StatelessWidget {
  const _TrasladoAvisoDialog({
    required this.icon,
    required this.color,
    required this.title,
    required this.buttonLabel,
    required this.buttonColor,
    required this.onPressed,
    this.resumen,
    this.message,
  });

  final TrasladoResumen? resumen;
  final IconData icon;
  final Color color;
  final String title;
  final String? message;
  final String buttonLabel;
  final Color buttonColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.paddingLarge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(AppSizes.paddingMedium),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(icon, size: 48, color: color),
              ),
              const SizedBox(height: 20),
              Text(title, style: AppTextStyles.title, textAlign: TextAlign.center),
              if (message != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(message!, style: AppTextStyles.body.copyWith(color: AppColors.gray700), textAlign: TextAlign.center),
              ],
              if (resumen != null) ...<Widget>[
                const SizedBox(height: 20),
                TrasladoResumenBox(resumen: resumen!),
              ],
              const SizedBox(height: AppSizes.spacingLarge),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: buttonColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text(buttonLabel, style: AppTextStyles.button),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Resumen compacto: paciente, fecha/hora, origen y destino
class TrasladoResumenBox extends StatelessWidget {
  const TrasladoResumenBox({super.key, required this.resumen});

  final TrasladoResumen resumen;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.person_outline, size: 18, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(resumen.paciente ?? 'No especificado', style: AppTextStyles.subtitle),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spacingMedium),
          Row(
            children: <Widget>[
              const Icon(Icons.access_time_outlined, size: 20, color: AppColors.primary),
              const SizedBox(width: 10),
              Text(
                resumen.fechaHora ?? '--/--/---- - --:--',
                style: AppTextStyles.titleSmall.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spacingMedium),
          _PuntoRuta(etiqueta: 'ORIGEN', texto: resumen.origen, color: AppColors.success),
          const SizedBox(height: 12),
          _PuntoRuta(etiqueta: 'DESTINO', texto: resumen.destino, color: AppColors.error),
        ],
      ),
    );
  }
}

class _PuntoRuta extends StatelessWidget {
  const _PuntoRuta({required this.etiqueta, required this.texto, required this.color});

  final String etiqueta;
  final String? texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(etiqueta, style: AppTextStyles.overline),
              const SizedBox(height: AppSizes.spacingXSmall),
              Text(
                texto ?? 'No especificado',
                style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
