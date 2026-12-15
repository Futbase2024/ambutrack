import 'package:ambutrack_web/app/flavors.dart';
import 'package:ambutrack_web/core/layout/shell/shell_navigation.dart';
import 'package:ambutrack_web/core/layout/shell/shell_preferences.dart';
import 'package:ambutrack_web/core/layout/shell/sidebar_empresa_selector.dart';
import 'package:ambutrack_web/core/layout/shell/sidebar_tiles.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/menu/domain/entities/menu_item.dart';
import 'package:material_ui/material_ui.dart';

const double kSidebarWidth = 264;
const double kSidebarCollapsedWidth = 72;

/// Altura de la cabecera del menú (igual que la barra superior)
const double kShellBarHeight = 64;

/// Menú lateral de la aplicación (264 px, plegable a 72 px)
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    required this.navigation,
    required this.path,
    required this.onNavigate,
    this.forceExpanded = false,
    super.key,
  });

  final ShellNavigation navigation;
  final String path;
  final ValueChanged<String> onNavigate;

  /// En modo cajón (pantallas estrechas) siempre se muestra desplegado
  final bool forceExpanded;

  @override
  Widget build(BuildContext context) {
    final ShellPreferences prefs = ShellPreferences.instance;
    return ListenableBuilder(
      listenable: prefs,
      builder: (BuildContext context, Widget? _) {
        final bool collapsed = prefs.collapsed && !forceExpanded;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: collapsed ? kSidebarCollapsedWidth : kSidebarWidth,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(right: BorderSide(color: AppColors.outline)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _SidebarHeader(
                collapsed: collapsed,
                onToggle: forceExpanded ? null : prefs.toggleCollapsed,
              ),
              SidebarEmpresaSelector(collapsed: collapsed),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 4, bottom: 12),
                  children: <Widget>[
                    _Favoritos(navigation: navigation, path: path, collapsed: collapsed, onNavigate: onNavigate),
                    for (final ShellNavGroup g in navigation.grupos) ...<Widget>[
                      if (g.title != null) SidebarGroupTitle(title: g.title!, collapsed: collapsed),
                      for (final MenuItem item in g.items)
                        SidebarModule(item: item, path: path, collapsed: collapsed, onNavigate: onNavigate),
                    ],
                  ],
                ),
              ),
              _SidebarFooter(collapsed: collapsed),
            ],
          ),
        );
      },
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader({required this.collapsed, required this.onToggle});

  final bool collapsed;

  /// null en modo cajón (no se puede plegar)
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final Widget toggle = onToggle == null
        ? const SizedBox.shrink()
        : _ToggleButton(collapsed: collapsed, onTap: onToggle!);
    return Container(
      height: kShellBarHeight,
      padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 16),
      alignment: Alignment.center,
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
      child: collapsed
          ? toggle
          : Row(
              children: <Widget>[
                const Image(image: AssetImage('lib/core/assets/logo_emertrack_simbolo.png'), width: 36, height: 36),
                const SizedBox(width: 10),
                const Expanded(child: _BrandText()),
                toggle,
              ],
            ),
    );
  }
}

class _BrandText extends StatelessWidget {
  const _BrandText();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text('EmerTrack', style: AppTypography.bodySemibold),
            if (F.appFlavor == Flavor.dev) ...<Widget>[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(999)),
                child: Text('DEV', style: AppTypography.label.copyWith(color: AppColors.warning, fontSize: 10)),
              ),
            ],
          ],
        ),
        Text('Gestión sanitaria', style: AppTypography.label),
      ],
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({required this.collapsed, required this.onTap});

  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: collapsed ? 'Desplegar menú' : 'Plegar menú',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: AppColors.surfaceSubtle,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            collapsed ? Icons.keyboard_double_arrow_right_rounded : Icons.view_sidebar_outlined,
            size: 20,
            color: AppColors.onSurfaceMuted,
          ),
        ),
      ),
    );
  }
}

class _Favoritos extends StatelessWidget {
  const _Favoritos({
    required this.navigation,
    required this.path,
    required this.collapsed,
    required this.onNavigate,
  });

  final ShellNavigation navigation;
  final String path;
  final bool collapsed;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final List<ShellDestino> favs = ShellPreferences.instance.favoritos
        .map((String r) => navigation.destinos.where((ShellDestino d) => d.route == r).firstOrNull)
        .whereType<ShellDestino>()
        .toList();
    if (favs.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SidebarGroupTitle(title: 'Favoritos', collapsed: collapsed),
        for (final ShellDestino d in favs)
          SidebarTile(
            icon: collapsed ? d.item.icon : Icons.star_rounded,
            iconColor: collapsed ? null : AppColors.warning,
            label: d.label,
            collapsed: collapsed,
            selected: d.route == path,
            onTap: () => onNavigate(d.route),
          ),
      ],
    );
  }
}

class _SidebarFooter extends StatelessWidget {
  const _SidebarFooter({required this.collapsed});

  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    const Widget punto = SizedBox(
      width: 8,
      height: 8,
      child: DecoratedBox(decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle)),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.outline))),
      child: collapsed
          ? const Tooltip(message: 'Centro de control activo', child: Center(child: punto))
          : Row(
              children: <Widget>[
                punto,
                const SizedBox(width: 10),
                Expanded(child: Text('Centro de control activo', style: AppTypography.label)),
              ],
            ),
    );
  }
}
