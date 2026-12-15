import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Tarjeta "Observaciones generales (opcional)" al final del formulario
class ChecklistObservacionesGenerales extends StatelessWidget {
  const ChecklistObservacionesGenerales({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder borde(Color color, {double width = 1}) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Observaciones generales',
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                ),
              ),
              Text('Opcional', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.newline,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurface),
            decoration: InputDecoration(
              hintText: 'Comentarios sobre el estado general del vehículo...',
              hintStyle: const TextStyle(color: AppColors.onSurfaceMuted),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: borde(AppColors.outline),
              enabledBorder: borde(AppColors.outline),
              focusedBorder: borde(AppColors.primary, width: 2),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dock inferior fijo: "Enviar checklist" (gris hasta revisar todos los elementos)
class ChecklistDockEnviar extends StatelessWidget {
  const ChecklistDockEnviar({super.key, required this.completo, required this.onEnviar});

  final bool completo;
  final VoidCallback onEnviar;

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: completo ? onEnviar : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.surfaceSubtle,
                disabledForegroundColor: AppColors.onSurface,
                textStyle: AppTextStyles.subtitle,
                shape: completo ? forma : forma.copyWith(side: const BorderSide(color: AppColors.outline)),
              ),
              child: const Text('Enviar checklist'),
            ),
          ),
        ),
      ),
    );
  }
}
