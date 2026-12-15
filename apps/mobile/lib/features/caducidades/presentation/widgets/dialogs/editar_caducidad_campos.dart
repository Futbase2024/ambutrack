import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'caducidad_dialog_parts.dart';

/// Campos auxiliares del diálogo [EditarCaducidadDialog] (editar_caducidad_dialog.dart)

/// Campo de texto con etiqueta del formulario de edición
class EditarCaducidadCampo extends StatelessWidget {
  const EditarCaducidadCampo({
    super.key,
    required this.label,
    required this.controller,
    required this.hintText,
    required this.icon,
    this.keyboardType,
    this.validator,
    this.maxLines = 1,
    this.textInputAction = TextInputAction.next,
    this.espacioInferior = true,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final TextInputType? keyboardType;
  final FormFieldValidator<String>? validator;
  final int maxLines;
  final TextInputAction textInputAction;

  /// Separación con el campo siguiente
  final bool espacioInferior;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: espacioInferior ? AppSizes.spacingMedium : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CaducidadDialogLabel(label, color: AppColors.gray900),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            maxLines: maxLines,
            decoration: caducidadInputDecoration(hintText: hintText, prefixIcon: icon, filled: false),
            validator: validator,
          ),
        ],
      ),
    );
  }
}

/// Campo que muestra la fecha de caducidad y abre el selector al pulsarlo
class EditarCaducidadSelectorFecha extends StatelessWidget {
  const EditarCaducidadSelectorFecha({super.key, required this.fecha, required this.onTap});

  final DateTime? fecha;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DateTime? f = fecha;
    final String texto = f != null
        ? '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}'
        : 'Sin fecha de caducidad';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: AppSizes.paddingMedium),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.gray400),
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined, color: AppColors.gray600, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                texto,
                style: AppTextStyles.body.copyWith(
                  fontWeight: FontWeight.w400,
                  color: f != null ? AppColors.gray900 : AppColors.gray500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Capa semitransparente con indicador mientras se guardan los cambios
class EditarCaducidadGuardandoOverlay extends StatelessWidget {
  const EditarCaducidadGuardandoOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
      child: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingLarge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: AppSizes.spacingMedium),
                Text('Guardando cambios...', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
