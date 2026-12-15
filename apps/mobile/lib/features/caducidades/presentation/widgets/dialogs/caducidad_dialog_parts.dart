import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Piezas comunes de los formularios en diálogo del módulo de caducidades
///
/// (Solicitar reposición, Registrar incidencia, Editar item)

/// Contenedor del diálogo: SafeArea + Dialog + scroll (evita overflow con teclado)
class CaducidadDialogShell extends StatelessWidget {
  const CaducidadDialogShell({super.key, required this.child, this.overlay});

  final Widget child;

  /// Capa opcional por encima del formulario (p. ej. indicador de guardado)
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.paddingLarge),
              child: child,
            ),
            if (overlay != null) Positioned.fill(child: overlay!),
          ],
        ),
      ),
    );
  }
}

/// Cabecera del diálogo: icono con fondo de color + título (+ subtítulo)
class CaducidadDialogHeader extends StatelessWidget {
  const CaducidadDialogHeader({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          ),
          child: Icon(icon, color: color, size: AppSizes.iconMedium),
        ),
        const SizedBox(width: AppSizes.spacingMedium),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.title),
              if (subtitle != null) ...[
                const SizedBox(height: AppSizes.spacingXSmall),
                Text(
                  subtitle!,
                  style: AppTextStyles.bodySmall.copyWith(height: 1.2),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Etiqueta de un campo del formulario
class CaducidadDialogLabel extends StatelessWidget {
  const CaducidadDialogLabel(this.texto, {super.key, this.color = AppColors.gray700});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacingSmall),
      child: Text(
        texto,
        style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: color, height: 1.2),
      ),
    );
  }
}

/// Botones Cancelar / Confirmar (alto mínimo 48px)
class CaducidadDialogBotones extends StatelessWidget {
  const CaducidadDialogBotones({
    super.key,
    required this.isProcessing,
    required this.confirmLabel,
    required this.color,
    required this.onConfirm,
    this.cancelResult,
    this.spinnerEnConfirmar = true,
  });

  final bool isProcessing;
  final String confirmLabel;
  final Color color;
  final VoidCallback onConfirm;

  /// Valor devuelto al cerrar con "Cancelar"
  final bool? cancelResult;

  /// Muestra un spinner dentro del botón mientras se procesa
  final bool spinnerEnConfirmar;

  @override
  Widget build(BuildContext context) {
    const Size minimo = Size(0, AppSizes.buttonHeightLarge);
    final RoundedRectangleBorder forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));

    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: isProcessing ? null : () => Navigator.of(context).pop(cancelResult),
            style: OutlinedButton.styleFrom(minimumSize: minimo, shape: forma),
            child: const Text('Cancelar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: isProcessing ? null : onConfirm,
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              minimumSize: minimo,
              shape: forma,
            ),
            child: isProcessing && spinnerEnConfirmar
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(confirmLabel),
          ),
        ),
      ],
    );
  }
}

/// Decoración estándar de los campos de texto de los diálogos
InputDecoration caducidadInputDecoration({
  required String hintText,
  IconData? prefixIcon,
  bool filled = true,
}) {
  return InputDecoration(
    hintText: hintText,
    prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSizes.radiusSmall)),
    filled: filled,
    fillColor: filled ? Colors.white : null,
  );
}
