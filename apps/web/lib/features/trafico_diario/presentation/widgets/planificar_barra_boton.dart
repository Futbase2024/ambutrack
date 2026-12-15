import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Botón de icono de la barra de la planificación (30×28, con tooltip).
/// [activo]: la vista u opción está encendida (fondo azul claro).
class PlanificarBarraBoton extends StatelessWidget {
  const PlanificarBarraBoton({
    required this.icon,
    this.tooltip,
    this.onPressed,
    this.activo = false,
    this.conFlecha = false,
    super.key,
  });

  final IconData icon;
  final String? tooltip;

  /// null = deshabilitado (salvo [conFlecha]: lo pulsa el menú que lo envuelve)
  final VoidCallback? onPressed;
  final bool activo;

  /// Abre un menú: muestra una flecha y no se pinta deshabilitado
  final bool conFlecha;

  @override
  Widget build(BuildContext context) {
    final bool habilitado = onPressed != null || conFlecha;
    final Color color = !habilitado
        ? AppColors.gray300
        : activo
        ? AppColors.primary
        : AppColors.gray600;
    final Widget caja = Container(
      height: 28,
      padding: EdgeInsets.symmetric(horizontal: conFlecha ? 4 : 6),
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(
        color: activo ? AppColors.primarySurface : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 18, color: color),
          if (conFlecha) Icon(Icons.arrow_drop_down, size: 16, color: color),
        ],
      ),
    );
    final Widget boton = onPressed == null
        ? caja
        : InkWell(onTap: onPressed, borderRadius: BorderRadius.circular(6), child: caja);
    final String? t = tooltip;
    return t == null ? boton : Tooltip(message: t, child: boton);
  }
}

/// Separador vertical entre grupos de la barra
class PlanificarBarraSeparador extends StatelessWidget {
  const PlanificarBarraSeparador({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 20, margin: const EdgeInsets.symmetric(horizontal: 6), color: AppColors.gray200);
  }
}
