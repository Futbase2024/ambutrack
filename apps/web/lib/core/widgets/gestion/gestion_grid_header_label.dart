part of 'gestion_grid.dart';

const TextStyle _headerStyle = TextStyle(
  fontSize: 11.5,
  fontWeight: FontWeight.w700,
  letterSpacing: 0.3,
  color: AppColors.tableHeaderText,
);

class _HeaderLabel extends StatelessWidget {
  const _HeaderLabel({
    required this.label,
    required this.sortable,
    required this.active,
    required this.ascending,
    required this.onTap,
    required this.filterable,
    required this.filtered,
    required this.onFilter,
    this.alignment = Alignment.centerLeft,
    this.icon,
    this.iconOnly = false,
    this.title,
  });

  final String label;
  final bool sortable;
  final bool active;
  final bool ascending;
  final VoidCallback onTap;
  final bool filterable;
  final bool filtered;
  final ValueChanged<BuildContext> onFilter;
  final Alignment alignment;
  final IconData? icon;
  final bool iconOnly;

  /// Título abreviado (null = [label]); [label] queda en el tooltip
  final String? title;

  /// Espacio fijo del embudo (separación + botón con padding)
  static const double _kFilterSpace = 20;

  /// Espacio fijo de la flecha de orden (separación + icono)
  static const double _kSortSpace = 16;

  /// Mínimo que se reserva al título antes de mostrar los iconos auxiliares
  static const double _kMinTitle = 20;

  @override
  Widget build(BuildContext context) {
    // En columnas estrechas (redimensionadas a mano) los iconos se ocultan
    // por prioridad para no desbordar: primero la flecha de orden inactiva,
    // después el embudo sin filtro activo.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double ancho = constraints.maxWidth;
        final bool showFilter = filterable && ancho >= _kFilterSpace + (filtered ? 0 : _kMinTitle);
        final double resto = ancho - (showFilter ? _kFilterSpace : 0);
        final bool showSort = sortable && resto >= _kSortSpace + (active ? 0 : _kMinTitle);
        return Row(
          children: <Widget>[
            Expanded(
              child: Tooltip(
                message: label,
                waitDuration: const Duration(milliseconds: 600),
                child: Align(
                  alignment: Alignment(alignment.x, 0),
                  child: _HeaderSortPart(label: this, showArrow: showSort),
                ),
              ),
            ),
            if (showFilter) ...<Widget>[
              const SizedBox(width: 2),
              _HeaderFilterButton(filtered: filtered, onFilter: onFilter),
            ],
          ],
        );
      },
    );
  }
}

/// Título + flecha de orden (pulsable si la columna es ordenable)
class _HeaderSortPart extends StatelessWidget {
  const _HeaderSortPart({required this.label, required this.showArrow});

  final _HeaderLabel label;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final _HeaderLabel l = label;
    final Color color = l.filtered ? AppColors.primary : AppColors.tableHeaderText;
    final Widget title = _HeaderTitle(
      label: l.title ?? l.label,
      color: color,
      icon: l.icon,
      iconOnly: l.iconOnly && l.icon != null,
    );
    if (!l.sortable) {
      return title;
    }
    return InkWell(
      onTap: l.onTap,
      child: !showArrow
          ? title
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(child: title),
                const SizedBox(width: 3),
                Icon(
                  l.active ? (l.ascending ? Icons.arrow_upward : Icons.arrow_downward) : Icons.unfold_more,
                  size: 13,
                  color: l.active ? AppColors.primary : AppColors.gray400,
                ),
              ],
            ),
    );
  }
}

/// Icono (opcional) + texto de la cabecera
class _HeaderTitle extends StatelessWidget {
  const _HeaderTitle({required this.label, required this.color, required this.icon, required this.iconOnly});

  final String label;
  final Color color;
  final IconData? icon;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final Widget text = Text(
      label.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _headerStyle.copyWith(color: color),
    );
    final IconData? i = icon;
    if (i == null) {
      return text;
    }
    final Widget iconWidget = Icon(i, size: iconOnly ? 17 : 14, color: color);
    if (iconOnly) {
      return iconWidget;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        iconWidget,
        const SizedBox(width: 5),
        Flexible(child: text),
      ],
    );
  }
}

/// Embudo de la cabecera (azul y relleno si la columna está filtrada)
class _HeaderFilterButton extends StatelessWidget {
  const _HeaderFilterButton({required this.filtered, required this.onFilter});

  final bool filtered;
  final ValueChanged<BuildContext> onFilter;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: filtered ? 'Filtro activo: pulsa para cambiarlo' : 'Filtrar columna',
      waitDuration: const Duration(milliseconds: 500),
      child: InkWell(
        onTap: () => onFilter(context),
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: filtered
              ? BoxDecoration(color: AppColors.primarySurface, borderRadius: BorderRadius.circular(4))
              : null,
          child: Icon(
            filtered ? Icons.filter_alt : Icons.filter_alt_outlined,
            size: 14,
            color: filtered ? AppColors.primary : AppColors.gray400,
          ),
        ),
      ),
    );
  }
}
