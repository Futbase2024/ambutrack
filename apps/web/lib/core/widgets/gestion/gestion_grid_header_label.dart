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

  @override
  Widget build(BuildContext context) {
    final Color color = filtered ? AppColors.primary : AppColors.tableHeaderText;
    final Widget title = _HeaderTitle(label: label, color: color, icon: icon, iconOnly: iconOnly && icon != null);
    final Widget sortPart = !sortable
        ? title
        : InkWell(
            onTap: onTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(child: title),
                const SizedBox(width: 3),
                Icon(
                  active ? (ascending ? Icons.arrow_upward : Icons.arrow_downward) : Icons.unfold_more,
                  size: 13,
                  color: active ? AppColors.primary : AppColors.gray400,
                ),
              ],
            ),
          );
    // El título ocupa todo el ancho libre (con su alineación); el embudo, a la derecha
    return Row(
      children: <Widget>[
        Expanded(
          child: Tooltip(
            message: label,
            waitDuration: const Duration(milliseconds: 600),
            child: Align(alignment: Alignment(alignment.x, 0), child: sortPart),
          ),
        ),
        if (filterable) ...<Widget>[
          const SizedBox(width: 2),
          _HeaderFilterButton(filtered: filtered, onFilter: onFilter),
        ],
      ],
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
