import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Ida o vuelta de un traslado, con su color para distinguirlos a simple vista
enum TipoTrasladoUi {
  ida('IDA', Icons.arrow_forward_rounded, AppColors.primary, AppColors.primarySoft),
  vuelta('VUELTA', Icons.keyboard_return_rounded, AppColors.trasladoVuelta, AppColors.trasladoVueltaSoft);

  const TipoTrasladoUi(this.texto, this.icon, this.color, this.fondo);

  final String texto;
  final IconData icon;
  final Color color;
  final Color fondo;

  /// Tipo del traslado; null si no lo indica
  static TipoTrasladoUi? de(TrasladoEntity traslado) {
    switch (traslado.tipoTraslado?.trim().toLowerCase()) {
      case 'ida':
        return ida;
      case 'vuelta':
        return vuelta;
      default:
        return null;
    }
  }

  /// Color de acento del traslado (azul si no tiene tipo)
  static Color colorDe(TrasladoEntity traslado) => de(traslado)?.color ?? AppColors.primary;
}

/// Etiqueta "IDA" / "VUELTA" ajustada al texto
class TipoTrasladoBadge extends StatelessWidget {
  const TipoTrasladoBadge({super.key, required this.tipo});

  final TipoTrasladoUi tipo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: tipo.fondo, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(tipo.icon, size: 14, color: tipo.color),
          const SizedBox(width: 4),
          Text(
            tipo.texto,
            style: AppTextStyles.caption.copyWith(fontSize: 12, color: tipo.color, letterSpacing: 0.4),
          ),
        ],
      ),
    );
  }
}
