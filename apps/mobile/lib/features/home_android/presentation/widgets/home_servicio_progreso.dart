import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../servicios/presentation/widgets/estado_traslado_ui.dart';

/// Mini progreso del traslado en la tarjeta de inicio (5 pasos del flujo)
///
/// Versión compacta de la línea de tiempo del detalle: segmentos + "Paso X de 5".
class HomeServicioProgreso extends StatelessWidget {
  const HomeServicioProgreso({super.key, required this.estado, this.conTexto = true});

  final EstadoTraslado? estado;

  /// `false` en la tarjeta sugerida: la línea de sugerencia ocupa su lugar
  final bool conTexto;

  static const List<String> _nombres = <String>['Recibido', 'En origen', 'A bordo', 'En destino', 'Fin'];

  @override
  Widget build(BuildContext context) {
    final int actual = estado?.indicePaso ?? -1;
    final String texto = actual >= 0
        ? 'Paso ${actual + 1} de ${_nombres.length} · ${_nombres[actual]}'
        : 'Sin iniciar · confirma la recepción';

    return Semantics(
      label: texto,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              for (int i = 0; i < _nombres.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 4),
                Expanded(child: _Segmento(hecho: i <= actual)),
              ],
            ],
          ),
          if (conTexto) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(fontSize: 11, color: AppColors.onSurfaceMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _Segmento extends StatelessWidget {
  const _Segmento({required this.hecho});

  final bool hecho;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 5,
      decoration: BoxDecoration(
        color: hecho ? AppColors.success : AppColors.outline,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
