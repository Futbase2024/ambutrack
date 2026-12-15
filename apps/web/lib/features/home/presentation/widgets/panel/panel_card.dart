import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta del sistema de diseño: blanca, borde de 1 px, radio 12 y sombra mínima
class PanelCard extends StatelessWidget {
  const PanelCard({required this.child, this.padding = const EdgeInsets.all(24), super.key});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
        boxShadow: const <BoxShadow>[BoxShadow(color: AppColors.cardShadow, blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: child,
    );
  }
}

/// Cabecera de tarjeta: título de sección, subtítulo y acción a la derecha
class PanelCardHeader extends StatelessWidget {
  const PanelCardHeader({required this.title, this.subtitle, this.trailing, super.key});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppTypography.sectionTitle),
              if (subtitle != null)
                Text(subtitle!, style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted)),
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

/// Badge en píldora ajustado al ancho del texto
class PanelPill extends StatelessWidget {
  const PanelPill({
    required this.text,
    required this.color,
    required this.background,
    this.dot = false,
    this.bordered = false,
    super.key,
  });

  final String text;
  final Color color;
  final Color background;

  /// Punto de color delante del texto (badges de estado)
  final bool dot;

  /// Borde gris (estado neutro / inactivo)
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: IntrinsicWidth(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: dot ? 10 : 8, vertical: 2),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(999),
            border: bordered ? Border.all(color: AppColors.outline) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (dot) ...<Widget>[
                Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: 6),
              ],
              Text(text, maxLines: 1, style: AppTypography.label.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Enlace de texto en color primario ("Ver todas", "Ajustar"…)
class PanelLink extends StatelessWidget {
  const PanelLink({required this.label, required this.onTap, this.arrow = false, super.key});

  final String label;
  final VoidCallback onTap;
  final bool arrow;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(label, style: AppTypography.tableCell.copyWith(color: AppColors.primary, fontWeight: FontWeight.w500)),
            if (arrow) ...<Widget>[
              const SizedBox(width: 4),
              const Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.primary),
            ],
          ],
        ),
      ),
    );
  }
}
