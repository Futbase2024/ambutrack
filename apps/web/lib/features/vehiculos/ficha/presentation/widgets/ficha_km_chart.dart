import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/cubit/ficha_km_mensual.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

const double _kAltoGrafico = 180;

String _capitalizar(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// Gráfico de líneas: km mensuales (azul) y consumo L/100 km (verde discontinuo)
class FichaKmChart extends StatelessWidget {
  const FichaKmChart({required this.serie, super.key});

  final List<KmMensual> serie;

  @override
  Widget build(BuildContext context) {
    final DateFormat mes = DateFormat('MMM', 'es_ES');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _Leyenda(),
        const SizedBox(height: 12),
        SizedBox(
          height: _kAltoGrafico,
          child: CustomPaint(painter: _LineasPainter(serie)),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            for (final KmMensual m in serie)
              Expanded(
                child: Column(
                  children: <Widget>[
                    Text(
                      _capitalizar(mes.format(m.mes).replaceAll('.', '')),
                      style: AppTypography.label.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                    Text(flotaKm(m.km), style: AppTypography.monoSm.copyWith(color: AppColors.onSurface)),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 16,
      children: <Widget>[
        _ItemLeyenda(color: AppColors.primary, label: 'Kilómetros'),
        _ItemLeyenda(color: AppColors.secondary, label: 'Consumo (L/100 km)', discontinua: true),
      ],
    );
  }
}

class _ItemLeyenda extends StatelessWidget {
  const _ItemLeyenda({required this.color, required this.label, this.discontinua = false});

  final Color color;
  final String label;
  final bool discontinua;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 16,
          height: discontinua ? 2 : 3,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppTypography.label.copyWith(color: AppColors.onSurfaceMuted)),
      ],
    );
  }
}

class _LineasPainter extends CustomPainter {
  const _LineasPainter(this.serie);

  final List<KmMensual> serie;

  @override
  void paint(Canvas canvas, Size size) {
    _cuadricula(canvas, size);
    if (serie.isEmpty) {
      return;
    }
    final double maxKm = serie.map((KmMensual m) => m.km).fold<double>(0, math.max);
    final double maxL = serie.map((KmMensual m) => m.consumoL100 ?? 0).fold<double>(0, math.max);
    final double paso = size.width / serie.length;
    double x(int i) => paso * i + paso / 2;
    double y(double v, double max) => max <= 0 ? size.height : size.height - (v / max) * (size.height - 16);

    final List<Offset> puntosKm = <Offset>[for (int i = 0; i < serie.length; i++) Offset(x(i), y(serie[i].km, maxKm))];
    final List<Offset> puntosL = <Offset>[
      for (int i = 0; i < serie.length; i++)
        if (serie[i].consumoL100 != null) Offset(x(i), y(serie[i].consumoL100!, maxL * 1.25)),
    ];

    canvas.drawPath(
      _path(puntosKm),
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    final Paint punto = Paint()..color = AppColors.primary;
    for (final Offset p in puntosKm) {
      canvas.drawCircle(p, 4, punto);
    }
    _discontinua(canvas, puntosL);
  }

  void _cuadricula(Canvas canvas, Size size) {
    final Paint linea = Paint()
      ..color = AppColors.outline
      ..strokeWidth = 1;
    for (int i = 0; i < 3; i++) {
      final double yy = size.height * i / 3 + 8;
      for (double xx = 0; xx < size.width; xx += 8) {
        canvas.drawLine(Offset(xx, yy), Offset(math.min(xx + 4, size.width), yy), linea);
      }
    }
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()..color = AppColors.outlineStrong,
    );
  }

  void _discontinua(Canvas canvas, List<Offset> puntos) {
    if (puntos.length < 2) {
      return;
    }
    final Paint verde = Paint()
      ..color = AppColors.secondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final ui.PathMetric m in _path(puntos).computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), verde);
      }
    }
  }

  static Path _path(List<Offset> puntos) {
    final Path p = Path();
    for (int i = 0; i < puntos.length; i++) {
      i == 0 ? p.moveTo(puntos[i].dx, puntos[i].dy) : p.lineTo(puntos[i].dx, puntos[i].dy);
    }
    return p;
  }

  @override
  bool shouldRepaint(covariant _LineasPainter oldDelegate) => oldDelegate.serie != serie;
}
