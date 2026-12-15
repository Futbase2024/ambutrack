import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// Pestaña de la barra inferior
class AppBottomNavItem {
  const AppBottomNavItem({
    required this.icon,
    required this.iconActivo,
    required this.etiqueta,
    this.requiereTurno = false,
  });

  final IconData icon;
  final IconData iconActivo;
  final String etiqueta;

  /// Solo accesible con el turno iniciado
  final bool requiereTurno;
}

/// Barra de navegación inferior (diseño Stitch 02_inicio)
///
/// Fondo blanco con borde superior, icono relleno en primario para la pestaña
/// activa y gris para el resto. Las que requieren turno se atenúan sin turno.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.indiceActual,
    required this.turnoActivo,
    required this.onSeleccionar,
  });

  final List<AppBottomNavItem> items;
  final int indiceActual;
  final bool turnoActivo;
  final ValueChanged<int> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
          child: Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: _NavBoton(
                    item: items[i],
                    activo: i == indiceActual,
                    atenuado: items[i].requiereTurno && !turnoActivo,
                    onTap: () => onSeleccionar(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botón individual de la barra (48px de alto mínimo)
class _NavBoton extends StatelessWidget {
  const _NavBoton({required this.item, required this.activo, required this.atenuado, required this.onTap});

  final AppBottomNavItem item;
  final bool activo;
  final bool atenuado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color base = activo ? AppColors.primary : AppColors.onSurfaceMuted;
    final Color color = atenuado ? base.withValues(alpha: 0.45) : base;

    return Semantics(
      selected: activo,
      button: true,
      label: item.etiqueta,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Column(
            // min: la barra solo ocupa su altura; con max se come toda la pantalla
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(activo ? item.iconActivo : item.icon, size: 24, color: color),
              const SizedBox(height: 2),
              Text(
                item.etiqueta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  letterSpacing: 0.1,
                  fontWeight: activo ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
