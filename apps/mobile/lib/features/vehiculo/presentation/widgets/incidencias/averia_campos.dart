import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'averia_selectores.dart';

InputDecoration _decoracion({required String hint, String? suffix}) {
  OutlineInputBorder borde(Color color, {double width = 1}) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    suffixText: suffix,
    hintStyle: const TextStyle(color: AppColors.onSurfaceMuted),
    filled: true,
    fillColor: AppColors.surfaceCard,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: borde(AppColors.outline),
    enabledBorder: borde(AppColors.outline),
    focusedBorder: borde(AppColors.primary, width: 2),
    errorBorder: borde(AppColors.error),
    focusedErrorBorder: borde(AppColors.error, width: 2),
  );
}

/// Descripción obligatoria (máx. 500) + kilometraje opcional
class AveriaCamposTexto extends StatelessWidget {
  const AveriaCamposTexto({
    super.key,
    required this.descripcionController,
    required this.kilometrajeController,
    required this.enabled,
  });

  final TextEditingController descripcionController;
  final TextEditingController kilometrajeController;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AveriaEtiqueta('Descripción'),
        TextFormField(
          controller: descripcionController,
          enabled: enabled,
          minLines: 3,
          maxLines: 6,
          maxLength: 500,
          textInputAction: TextInputAction.newline,
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurface),
          decoration: _decoracion(hint: 'Describe los síntomas o el fallo detectado...'),
          validator: (String? v) => (v == null || v.trim().isEmpty) ? 'Describe la avería' : null,
        ),
        const SizedBox(height: 12),
        const AveriaEtiqueta('Kilometraje', trailing: 'Opcional'),
        TextFormField(
          controller: kilometrajeController,
          enabled: enabled,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
          style: AppTextStyles.body.copyWith(
            color: AppColors.onSurface,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
          decoration: _decoracion(hint: 'Ej: 145000', suffix: 'km'),
        ),
      ],
    );
  }
}

/// Dock inferior fijo con "Enviar reporte"
class AveriaDockEnviar extends StatelessWidget {
  const AveriaDockEnviar({super.key, required this.enviando, required this.onEnviar});

  final bool enviando;
  final VoidCallback onEnviar;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: enviando ? null : onEnviar,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.gray300,
                textStyle: AppTextStyles.subtitle,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: enviando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send, size: 20),
              label: Text(enviando ? 'Enviando...' : 'Enviar reporte'),
            ),
          ),
        ),
      ),
    );
  }
}
