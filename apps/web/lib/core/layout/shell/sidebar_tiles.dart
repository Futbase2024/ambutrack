import 'package:ambutrack_web/core/layout/shell/shell_navigation.dart';
import 'package:ambutrack_web/core/layout/shell/shell_preferences.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/menu/domain/entities/menu_item.dart';
import 'package:flutter/material.dart';

/// Título de grupo del menú lateral ("OPERACIÓN")
class SidebarGroupTitle extends StatelessWidget {
  const SidebarGroupTitle({required this.title, required this.collapsed, super.key});

  final String title;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    if (collapsed) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 18),
        child: Divider(height: 1, color: AppColors.outline),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 6),
      child: Text(
        title.toUpperCase(),
        style: AppTypography.label.copyWith(letterSpacing: 0.6),
      ),
    );
  }
}

/// Fila navegable del menú lateral
class SidebarTile extends StatelessWidget {
  const SidebarTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.collapsed,
    this.indent = false,
    this.iconColor,
    this.trailing,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool collapsed;
  final bool indent;

  /// Color fijo del icono (p. ej. estrella ámbar de favoritos)
  final Color? iconColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final Color fg = selected ? AppColors.primary : (indent ? AppColors.onSurfaceMuted : AppColors.onSurface);
    final Color iconFg = iconColor ?? (selected ? AppColors.primary : AppColors.onSurfaceMuted);
    final TextStyle style = (indent ? AppTypography.tableCell : AppTypography.bodyMedium).copyWith(
      color: fg,
      fontWeight: selected ? FontWeight.w600 : (indent ? FontWeight.w400 : FontWeight.w500),
    );
    final Widget tile = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
      child: Material(
        color: selected ? AppColors.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(indent ? 6 : 10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: AppColors.surfaceSubtle,
          child: SizedBox(
            height: indent ? 30 : 36,
            child: Stack(
              children: <Widget>[
                if (selected && !collapsed && !indent)
                  const Positioned(left: 0, top: 6, bottom: 6, child: _BarraActiva()),
                Padding(
                  padding: EdgeInsets.only(left: collapsed ? 0 : (indent ? 42 : 12), right: 8),
                  child: Align(
                    alignment: collapsed ? Alignment.center : Alignment.centerLeft,
                    child: collapsed
                        ? Icon(icon, size: 20, color: iconFg)
                        : Row(
                            children: <Widget>[
                              if (!indent) ...<Widget>[
                                Icon(icon, size: 20, color: iconFg),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
                              ),
                              if (trailing != null) trailing!,
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return collapsed ? Tooltip(message: label, waitDuration: const Duration(milliseconds: 300), child: tile) : tile;
  }
}

/// Barra de 3 px a la izquierda del elemento activo
class _BarraActiva extends StatelessWidget {
  const _BarraActiva();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.horizontal(right: Radius.circular(6)),
      ),
    );
  }
}

/// Módulo del menú (con o sin submenú)
class SidebarModule extends StatelessWidget {
  const SidebarModule({
    required this.item,
    required this.path,
    required this.collapsed,
    required this.onNavigate,
    super.key,
  });

  final MenuItem item;
  final String path;
  final bool collapsed;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final bool activo = ShellNavigation.contiene(item, path);
    if (!item.hasChildren) {
      return SidebarTile(
        icon: item.icon,
        label: item.label,
        selected: activo,
        collapsed: collapsed,
        onTap: () => onNavigate(item.route!),
      );
    }
    if (collapsed) {
      return _CollapsedModule(item: item, path: path, activo: activo, onNavigate: onNavigate);
    }
    final ShellPreferences prefs = ShellPreferences.instance;
    final bool expanded = prefs.isExpanded(item.key) || activo;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SidebarTile(
          icon: item.icon,
          label: item.label,
          selected: activo && !expanded,
          collapsed: false,
          onTap: () => prefs.setExpanded(item.key, expanded: !prefs.isExpanded(item.key)),
          trailing: Icon(
            expanded ? Icons.expand_more_rounded : Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.onSurfaceMuted,
          ),
        ),
        if (expanded)
          for (final MenuItem c in item.children)
            if (c.route != null)
              SidebarTile(
                icon: c.icon,
                label: c.label,
                indent: true,
                collapsed: false,
                selected: ShellNavigation.contiene(c, path),
                onTap: () => onNavigate(c.route!),
              ),
      ],
    );
  }
}

/// Módulo en modo contraído: icono que abre un menú flotante con las pantallas
class _CollapsedModule extends StatelessWidget {
  const _CollapsedModule({
    required this.item,
    required this.path,
    required this.activo,
    required this.onNavigate,
  });

  final MenuItem item;
  final String path;
  final bool activo;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      alignmentOffset: const Offset(66, -36),
      style: const MenuStyle(
        backgroundColor: WidgetStatePropertyAll<Color>(Colors.white),
        padding: WidgetStatePropertyAll<EdgeInsets>(EdgeInsets.symmetric(vertical: 4)),
      ),
      menuChildren: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
          child: Text(
            item.label.toUpperCase(),
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.gray500),
          ),
        ),
        for (final MenuItem c in item.children)
          if (c.route != null)
            MenuItemButton(
              onPressed: () => onNavigate(c.route!),
              leadingIcon: Icon(c.icon, size: 16),
              style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll<Color>(
                  ShellNavigation.contiene(c, path) ? AppColors.primary : AppColors.gray800,
                ),
                textStyle: const WidgetStatePropertyAll<TextStyle>(TextStyle(fontSize: 13)),
              ),
              child: Text(c.label),
            ),
      ],
      builder: (BuildContext context, MenuController menu, Widget? _) => SidebarTile(
        icon: item.icon,
        label: item.label,
        selected: activo,
        collapsed: true,
        onTap: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}
