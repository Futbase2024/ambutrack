import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Decoración común de `AppDropdown` y `AppSearchableDropdown`
/// (campo con etiqueta flotante e icono a la izquierda).
class AppDropdownStyle {
  const AppDropdownStyle._();

  static TextStyle get value => GoogleFonts.inter(
    fontSize: AppSizes.fontSmall,
    color: AppColors.textPrimaryLight,
    fontWeight: FontWeight.w500,
  );

  static OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
    borderSide: BorderSide(color: color, width: width),
  );

  static InputDecoration decoration({
    required bool enabled,
    String? label,
    String? hint,
    IconData? prefixIcon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 18, color: AppColors.primary) : null,
      suffixIcon: suffix,
      filled: true,
      fillColor: enabled ? Colors.white : AppColors.gray50,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: prefixIcon != null ? 12 : 16, vertical: 12),
      border: _border(AppColors.gray300, 1.5),
      enabledBorder: _border(AppColors.gray300, 1.5),
      focusedBorder: _border(AppColors.primary, 2),
      errorBorder: _border(AppColors.error, 1.5),
      focusedErrorBorder: _border(AppColors.error, 2),
      disabledBorder: _border(AppColors.gray200, 1.5),
      labelStyle: GoogleFonts.inter(
        fontSize: AppSizes.fontSmall,
        color: AppColors.textSecondaryLight,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelStyle: GoogleFonts.inter(
        fontSize: AppSizes.fontSmall,
        color: AppColors.primary,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: GoogleFonts.inter(fontSize: AppSizes.fontSmall, color: AppColors.gray400),
    );
  }
}

/// Iconos a la derecha del campo: limpiar (opcional) + flecha
class AppDropdownSuffix extends StatelessWidget {
  const AppDropdownSuffix({required this.open, required this.enabled, this.onClear, this.icon, super.key});

  final bool open;
  final bool enabled;
  final VoidCallback? onClear;

  /// Icono de la flecha (por defecto expand_more girando al abrir)
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final Color color = !enabled
        ? AppColors.gray400
        : open
        ? AppColors.primary
        : AppColors.gray500;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (onClear != null)
          IconButton(
            icon: const Icon(Icons.close, size: 16),
            color: AppColors.gray500,
            tooltip: 'Quitar',
            visualDensity: VisualDensity.compact,
            onPressed: onClear,
          ),
        AnimatedRotation(
          turns: open && icon == null ? 0.5 : 0,
          duration: const Duration(milliseconds: 150),
          child: Icon(icon ?? Icons.expand_more, size: 20, color: color),
        ),
        const SizedBox(width: 10),
      ],
    );
  }
}
