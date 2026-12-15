import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../estado_traslado_ui.dart';

/// Cabecera compacta del detalle: botón atrás circular + badge de estado.
///
/// Sustituye al mapa de la maqueta Stitch: un mapa estático con línea recta
/// no ayudaba a conducir (para eso está "Navegar") y empujaba hacia abajo la
/// información del paciente.
class DetalleCabecera extends StatelessWidget {
  const DetalleCabecera({super.key, required this.estado});

  final EstadoTraslado? estado;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.surfaceSubtle,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Material(
            color: AppColors.surfaceCard,
            shape: const CircleBorder(side: BorderSide(color: AppColors.outline)),
            elevation: 1,
            child: IconButton(
              tooltip: 'Volver a Mis servicios',
              icon: const Icon(Icons.arrow_back, size: 22, color: AppColors.onSurface),
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          if (estado != null) _BadgeEstado(estado: estado!),
        ],
      ),
    );
  }
}

class _BadgeEstado extends StatelessWidget {
  const _BadgeEstado({required this.estado});

  final EstadoTraslado estado;

  @override
  Widget build(BuildContext context) {
    final Color color = estado.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.12), AppColors.surfaceCard),
        borderRadius: BorderRadius.circular(999),
        boxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 2, offset: const Offset(0, 1)),
        ],
      ),
      child: Text(
        estado.label,
        style: AppTextStyles.caption.copyWith(fontSize: 13, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
