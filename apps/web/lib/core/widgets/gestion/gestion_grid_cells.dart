part of 'gestion_grid.dart';

/// Celda con ancho fijo o flexible
class _GridCell extends StatelessWidget {
  const _GridCell({
    required this.child,
    this.flex = 1,
    this.width,
    this.alignment = Alignment.centerLeft,
    this.padding = const EdgeInsets.symmetric(horizontal: 8),
  });

  final Widget child;
  final int flex;
  final double? width;
  final Alignment alignment;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final Widget content = Container(
      alignment: alignment,
      padding: padding,
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: AppColors.gray200, width: 0.5)),
      ),
      child: child,
    );
    if (width != null) {
      return SizedBox(width: width, child: content);
    }
    return Expanded(flex: flex, child: content);
  }
}

/// Casilla compacta para marcar filas
class _RowCheck extends StatelessWidget {
  const _RowCheck({required this.value, required this.onTap});

  final bool? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool on = value ?? true;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Icon(
        value == null
            ? Icons.indeterminate_check_box
            : on
            ? Icons.check_box
            : Icons.check_box_outline_blank,
        size: 18,
        color: value == false ? AppColors.gray400 : AppColors.primary,
      ),
    );
  }
}
