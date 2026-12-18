import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Tarjeta base del rediseño Stitch: fondo blanco, borde y sombra sutil
///
/// - [destacada]: borde primario de 2px y radio 16 (p. ej. siguiente servicio).
/// - [colorBorde] / [radio]: personalizan el borde (también el de la destacada).
/// - [colorFondo]: fondo teñido para avisos que deben destacar (p. ej. alertas).
class AppTarjeta extends StatelessWidget {
  const AppTarjeta({
    super.key,
    required this.child,
    this.onTap,
    this.destacada = false,
    this.colorBorde,
    this.colorFondo,
    this.radio,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool destacada;
  final Color? colorBorde;
  final Color? colorFondo;
  final double? radio;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final BorderRadius borde = BorderRadius.circular(radio ?? (destacada ? 16 : 12));

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borde,
        boxShadow: <BoxShadow>[
          BoxShadow(color: AppColors.onSurface.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Material(
        color: colorFondo ?? AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: borde,
          side: destacada
              ? BorderSide(color: colorBorde ?? AppColors.primary, width: 2)
              : BorderSide(color: colorBorde ?? AppColors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
