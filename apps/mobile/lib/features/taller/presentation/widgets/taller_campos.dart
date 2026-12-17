import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';

/// Decoración de los campos de texto del taller (estilo Stitch)
InputDecoration decoracionTaller(String pista) => InputDecoration(
  hintText: pista,
  hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
  filled: true,
  fillColor: AppColors.surface,
  isDense: true,
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: AppColors.outline),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
  ),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
);

/// Etiqueta encima de un campo
class TallerEtiqueta extends StatelessWidget {
  const TallerEtiqueta(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(texto, style: JefaturaTexto.labelMd),
    );
  }
}

/// Botón principal ancho (relleno del [color] indicado)
class TallerBotonPrincipal extends StatelessWidget {
  const TallerBotonPrincipal({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.color = AppColors.primary,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ButtonStyle estilo = FilledButton.styleFrom(
      backgroundColor: color,
      minimumSize: const Size.fromHeight(48),
      textStyle: JefaturaTexto.labelLg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
    final IconData? i = icono;
    if (i == null) {
      return FilledButton(onPressed: onPressed, style: estilo, child: Text(texto));
    }
    return FilledButton.icon(onPressed: onPressed, style: estilo, icon: Icon(i, size: 20), label: Text(texto));
  }
}

/// Botón secundario ancho tintado del [color] de la acción
class TallerBotonTintado extends StatelessWidget {
  const TallerBotonTintado({
    super.key,
    required this.texto,
    required this.icono,
    required this.color,
    required this.onPressed,
  });

  final String texto;
  final IconData icono;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icono, size: 20, color: color),
      label: Text(texto),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: AppColors.onSurface,
        textStyle: JefaturaTexto.labelLg,
        side: BorderSide(color: color.withValues(alpha: 0.4)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

/// Cabecera de una hoja inferior: título y botón de cerrar
class TallerCabeceraSheet extends StatelessWidget {
  const TallerCabeceraSheet({super.key, required this.titulo});

  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(titulo, style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded, color: AppColors.onSurfaceMuted),
          tooltip: 'Cerrar',
        ),
      ],
    );
  }
}
