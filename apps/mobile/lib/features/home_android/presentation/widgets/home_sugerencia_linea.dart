import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/siguiente_accion.dart';

/// "★ Dejar primero: cita 13:00 · faltan 8 min" con color según la hora:
/// gris si hay margen, naranja si quedan 10 min o menos, rojo con retraso
class HomeSugerenciaLinea extends StatelessWidget {
  const HomeSugerenciaLinea({super.key, required this.sugerencia});

  final SugerenciaAccion sugerencia;

  static String? _tiempo(int? minutos) {
    if (minutos == null) return null;
    if (minutos < 0) return 'retraso de ${_duracion(-minutos)}';
    if (minutos == 0) return 'es la hora';
    return 'faltan ${_duracion(minutos)}';
  }

  static String _duracion(int min) {
    if (min < 60) return '$min min';
    final int h = min ~/ 60;
    final int m = min % 60;
    return m == 0 ? '$h h' : '$h h $m min';
  }

  @override
  Widget build(BuildContext context) {
    final DateTime ahora = DateTime.now();
    final UrgenciaAccion? urgencia = sugerencia.urgencia(ahora);
    final String? tiempo = _tiempo(sugerencia.minutosRestantes(ahora));
    final Color color = switch (urgencia) {
      UrgenciaAccion.tarde => AppColors.error,
      UrgenciaAccion.pronto => AppColors.warning,
      _ => AppColors.onSurfaceMuted,
    };
    final Color fondo = switch (urgencia) {
      UrgenciaAccion.tarde => AppColors.error.withValues(alpha: 0.08),
      UrgenciaAccion.pronto => AppColors.warning.withValues(alpha: 0.10),
      _ => AppColors.surfaceSubtle,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: <Widget>[
          Icon(
            urgencia == UrgenciaAccion.tarde ? Icons.schedule_rounded : Icons.star_rounded,
            size: 16,
            color: urgencia == null || urgencia == UrgenciaAccion.holgada ? AppColors.primary : color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: sugerencia.motivo,
                    style: const TextStyle(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                  ),
                  if (tiempo != null)
                    TextSpan(
                      text: ' · $tiempo',
                      style: TextStyle(color: color, fontWeight: FontWeight.w700),
                    ),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
