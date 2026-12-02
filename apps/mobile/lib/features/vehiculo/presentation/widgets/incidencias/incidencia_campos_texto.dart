import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'incidencia_form_fields.dart';

/// Campos de texto: título, descripción y kilometraje.
class IncidenciaCamposTexto extends StatelessWidget {
  const IncidenciaCamposTexto({
    super.key,
    required this.tituloController,
    required this.descripcionController,
    required this.kilometrajeController,
    required this.enabled,
  });

  final TextEditingController tituloController;
  final TextEditingController descripcionController;
  final TextEditingController kilometrajeController;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const IncidenciaFieldLabel('Título', required: true),
        TextFormField(
          controller: tituloController,
          enabled: enabled,
          maxLength: 100,
          textInputAction: TextInputAction.next,
          decoration: incidenciaInputDecoration(hintText: 'Ej: Fuga de aceite en el motor', counterText: ''),
          validator: (v) => _validarTexto(v, vacio: 'El título es obligatorio', max: 100),
        ),
        const SizedBox(height: AppSizes.spacingMedium),
        const IncidenciaFieldLabel('Descripción', required: true),
        TextFormField(
          controller: descripcionController,
          maxLines: 5,
          maxLength: 500,
          enabled: enabled,
          textInputAction: TextInputAction.newline,
          decoration: incidenciaInputDecoration(hintText: 'Describe detalladamente el problema detectado...'),
          validator: (v) => _validarTexto(v, vacio: 'La descripción es obligatoria', max: 500),
        ),
        const SizedBox(height: AppSizes.spacingMedium),
        const IncidenciaFieldLabel('Kilometraje Actual', required: true),
        TextFormField(
          controller: kilometrajeController,
          enabled: enabled,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: incidenciaInputDecoration(hintText: 'Ej: 45000', suffixText: 'km'),
          validator: _validarKilometraje,
        ),
      ],
    );
  }

  static String? _validarTexto(String? value, {required String vacio, required int max}) {
    if (value == null || value.trim().isEmpty) return vacio;
    if (value.trim().length > max) return 'Máximo $max caracteres';
    return null;
  }

  static String? _validarKilometraje(String? value) {
    if (value == null || value.trim().isEmpty) return 'El kilometraje es obligatorio';
    final double? km = double.tryParse(value.trim());
    if (km == null) return 'Ingresa un kilometraje válido';
    if (km <= 0) return 'El kilometraje debe ser mayor a 0';
    return null;
  }
}

/// Botón principal de envío del formulario.
class IncidenciaBotonReportar extends StatelessWidget {
  const IncidenciaBotonReportar({super.key, required this.isLoading, required this.onPressed});

  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.buttonHeightLarge,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.gray300,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text('Reportar Incidencia', style: AppTextStyles.button.copyWith(color: Colors.white)),
      ),
    );
  }
}
