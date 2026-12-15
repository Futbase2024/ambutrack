import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../domain/services/checklist_detalle.dart';

/// Gráfico circular OK / Falta / Dañado con el % OK en el centro
class ChecklistDonut extends StatelessWidget {
  const ChecklistDonut({super.key, required this.conteo, required this.porcentajeOk});

  final ChecklistConteo conteo;
  final int porcentajeOk;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$porcentajeOk% OK, ${conteo.faltas} faltas, ${conteo.danados} dañados',
      child: SizedBox.square(
        dimension: 96,
        child: CustomPaint(
          painter: _DonutPainter(conteo),
          child: Center(
            child: Text(
              '$porcentajeOk%',
              style: AppTextStyles.subtitle.copyWith(
                color: AppColors.onSurface,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.conteo);

  final ChecklistConteo conteo;

  static const double _grosor = 11.5;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Rect.fromCircle(center: size.center(Offset.zero), radius: (size.width - _grosor) / 2 - 3);
    final Paint pincel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _grosor;

    canvas.drawArc(rect, 0, 2 * math.pi, false, pincel..color = AppColors.outline);
    if (conteo.total == 0) return;

    double inicio = -math.pi / 2;
    for (final (int valor, Color color) in <(int, Color)>[
      (conteo.ok, AppColors.success),
      (conteo.faltas, AppColors.warning),
      (conteo.danados, AppColors.emergency),
    ]) {
      if (valor == 0) continue;
      final double barrido = 2 * math.pi * valor / conteo.total;
      canvas.drawArc(rect, inicio, barrido, false, pincel..color = color);
      inicio += barrido;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.conteo.ok != conteo.ok || old.conteo.faltas != conteo.faltas || old.conteo.danados != conteo.danados;
}
