import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Botones flotantes del mapa de planificación: ampliar a toda la página y
/// abrirlo en otra ventana (para llevarlo a un segundo monitor)
class ControlesVistaMapa extends StatelessWidget {
  const ControlesVistaMapa({
    required this.ampliado,
    required this.onAmpliar,
    required this.onVentana,
    super.key,
  });

  final bool ampliado;
  final VoidCallback onAmpliar;
  final VoidCallback onVentana;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _Boton(
              icono: ampliado ? Icons.close_fullscreen : Icons.open_in_full,
              tooltip: ampliado ? 'Reducir mapa' : 'Ampliar mapa',
              activo: ampliado,
              onPressed: onAmpliar,
            ),
            _Boton(
              icono: Icons.open_in_new,
              tooltip: 'Abrir el mapa en otra ventana',
              onPressed: onVentana,
            ),
          ],
        ),
      ),
    );
  }
}

class _Boton extends StatelessWidget {
  const _Boton({required this.icono, required this.tooltip, required this.onPressed, this.activo = false});

  final IconData icono;
  final String tooltip;
  final VoidCallback onPressed;
  final bool activo;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: activo ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      icon: Icon(icono, size: 18, color: activo ? AppColors.primary : AppColors.gray700),
    );
  }
}
