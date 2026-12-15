import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'estado_traslado_ui.dart';

/// Badge para mostrar el estado de un traslado
/// Ajusta automáticamente su ancho al contenido (usando IntrinsicWidth)
class EstadoTrasladoBadge extends StatelessWidget {
  const EstadoTrasladoBadge({
    required this.estado,
    this.showIcon = false,
    super.key,
  });

  final EstadoTraslado estado;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final Color color = estado.color;
    final screenWidth = MediaQuery.of(context).size.width;
    final isNarrow = screenWidth < 600;

    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isNarrow ? 8 : 12,
            vertical: isNarrow ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showIcon) ...[
                Icon(
                  estado.icono,
                  size: isNarrow ? 14 : 18,
                  color: color,
                ),
                SizedBox(width: isNarrow ? 4 : 6),
              ],
              Flexible(
                child: Text(
                  estado.label,
                  style: TextStyle(
                    color: color,
                    fontSize: isNarrow ? 11 : 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
