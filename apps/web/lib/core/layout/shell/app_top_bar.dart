import 'package:ambutrack_web/core/layout/shell/app_sidebar.dart';
import 'package:ambutrack_web/core/layout/shell/shell_navigation.dart';
import 'package:ambutrack_web/core/layout/shell/shell_preferences.dart';
import 'package:ambutrack_web/core/layout/shell/top_bar_actions.dart';
import 'package:ambutrack_web/core/layout/shell/top_bar_usuario.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Ancho por debajo del cual la barra superior se compacta
const double _kAnchoCompacto = 900;

/// Barra superior de 64 px: migas de pan, buscador global, alertas,
/// notificaciones y usuario
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    required this.navigation,
    required this.path,
    required this.onSearch,
    this.onMenu,
    super.key,
  });

  final ShellNavigation navigation;
  final String path;
  final VoidCallback onSearch;

  /// Solo en pantallas estrechas: abre el menú lateral como cajón
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    final ShellDestino? destino = navigation.destinoDe(path);
    final bool compacto = MediaQuery.sizeOf(context).width < _kAnchoCompacto;
    return Container(
      height: kShellBarHeight,
      padding: EdgeInsets.symmetric(horizontal: compacto ? 12 : 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: <Widget>[
          if (onMenu != null) ...<Widget>[
            TopBarIconButton(icon: Icons.menu_rounded, tooltip: 'Menú', onTap: onMenu!),
            const SizedBox(width: 12),
          ],
          Flexible(flex: 2, child: _Breadcrumb(destino: destino, path: path)),
          const SizedBox(width: 24),
          Expanded(
            flex: 3,
            child: Align(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: _SearchButton(onTap: onSearch, compacto: compacto),
              ),
            ),
          ),
          const SizedBox(width: 24),
          const TopBarAlertasCaducidad(),
          const SizedBox(width: 12),
          const TopBarNotificaciones(),
          Container(width: 1, height: 24, margin: const EdgeInsets.symmetric(horizontal: 16), color: AppColors.outline),
          TopBarUsuario(compacto: compacto),
        ],
      ),
    );
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.destino, required this.path});

  final ShellDestino? destino;
  final String path;

  /// "/taller/ordenes-reparacion" → "Ordenes reparacion" (pantallas fuera del menú)
  static String _tituloDesdeRuta(String path) {
    final List<String> partes = path.split('/').where((String s) => s.isNotEmpty).toList();
    // "/flota/vehiculo/:id" termina en un UUID: se muestra el nombre de la pantalla
    if (partes.length == 3 && partes[0] == 'flota' && partes[1] == 'vehiculo') {
      return 'Ficha de vehículo';
    }
    final String last = partes.lastOrNull ?? '';
    if (last.isEmpty) {
      return '';
    }
    final String t = last.replaceAll('-', ' ').replaceAll('_', ' ');
    return '${t[0].toUpperCase()}${t.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    final ShellDestino? d = destino;
    final String titulo = d?.label ?? (path == '/' ? 'Dashboard' : _tituloDesdeRuta(path));
    final TextStyle muted = AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted);
    return Row(
      children: <Widget>[
        InkWell(
          onTap: () => context.go('/'),
          borderRadius: BorderRadius.circular(6),
          child: Text('Inicio', style: muted),
        ),
        const _Chevron(),
        if (d?.parent != null) ...<Widget>[
          Flexible(child: Text(d!.parent!.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted)),
          const _Chevron(),
        ],
        Flexible(
          child: Text(
            titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        if (d != null && d.route != '/') _FavoritoToggle(route: d.route),
      ],
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.onSurfaceMuted),
    );
  }
}

class _FavoritoToggle extends StatelessWidget {
  const _FavoritoToggle({required this.route});

  final String route;

  @override
  Widget build(BuildContext context) {
    final ShellPreferences prefs = ShellPreferences.instance;
    return ListenableBuilder(
      listenable: prefs,
      builder: (BuildContext context, Widget? _) {
        final bool fav = prefs.isFavorito(route);
        return IconButton(
          tooltip: fav ? 'Quitar de favoritos' : 'Añadir a favoritos',
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          icon: Icon(
            fav ? Icons.star_rounded : Icons.star_outline_rounded,
            color: fav ? AppColors.warning : AppColors.disabled,
          ),
          onPressed: () => prefs.toggleFavorito(route),
        );
      },
    );
  }
}

/// Buscador global (abre la paleta de Ctrl/⌘ + K)
class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onTap, required this.compacto});

  final VoidCallback onTap;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: <Widget>[
                const Icon(Icons.search_rounded, size: 18, color: AppColors.onSurfaceMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    compacto ? 'Buscar…' : 'Buscar pantalla, servicio, matrícula o DNI…',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                ),
                if (!compacto)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: Text('Ctrl K', style: AppTypography.monoSm),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
