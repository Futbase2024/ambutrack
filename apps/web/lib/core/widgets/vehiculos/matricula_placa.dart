import 'dart:math' as math;

import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Matrícula con el aspecto de una placa española: banda azul UE con
/// estrellas y "E", fondo blanco y borde negro.
///
/// El formato actual (4 cifras + 3 letras) se muestra como "0538 MYC";
/// los formatos antiguos se muestran tal cual.
class MatriculaPlaca extends StatelessWidget {
  const MatriculaPlaca({required this.matricula, this.alto = 44, super.key});

  final String matricula;

  /// Alto de la placa; el resto de medidas son proporcionales
  final double alto;

  static final RegExp _formatoActual = RegExp(r'^(\d{4})\s*-?\s*([A-Z]{3})$');

  /// "0538MYC" → "0538 MYC"
  static String formatear(String matricula) {
    final String m = matricula.trim().toUpperCase();
    final RegExpMatch? r = _formatoActual.firstMatch(m);
    return r == null ? m : '${r.group(1)} ${r.group(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final double banda = alto * 0.5;
    return Container(
      height: alto,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(alto * 0.12),
        border: Border.all(width: alto * 0.05),
        boxShadow: const <BoxShadow>[BoxShadow(color: AppColors.cardShadow, blurRadius: 6, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: banda,
            color: AppColors.placaUeAzul,
            padding: EdgeInsets.symmetric(vertical: alto * 0.08),
            child: Column(
              children: <Widget>[
                const Expanded(child: CustomPaint(size: Size.infinite, painter: _EstrellasUePainter())),
                Text(
                  'E',
                  style: GoogleFonts.barlowSemiCondensed(
                    fontSize: alto * 0.3,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: alto * 0.28),
            child: Text(
              formatear(matricula),
              maxLines: 1,
              style: GoogleFonts.barlowSemiCondensed(
                fontSize: alto * 0.62,
                height: 1,
                fontWeight: FontWeight.w600,
                letterSpacing: alto * 0.04,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Círculo de 12 estrellas amarillas de la bandera europea
class _EstrellasUePainter extends CustomPainter {
  const _EstrellasUePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Offset centro = size.center(Offset.zero);
    final double radio = math.min(size.width, size.height) * 0.36;
    final double estrella = radio * 0.24;
    final Paint paint = Paint()..color = AppColors.placaUeEstrellas;
    for (int i = 0; i < 12; i++) {
      final double a = 2 * math.pi * i / 12;
      _estrella(canvas, centro + Offset(math.cos(a), math.sin(a)) * radio, estrella, paint);
    }
  }

  void _estrella(Canvas canvas, Offset c, double r, Paint paint) {
    final Path p = Path();
    for (int i = 0; i < 10; i++) {
      final double rr = i.isEven ? r : r * 0.45;
      final double a = -math.pi / 2 + math.pi * i / 5;
      final Offset o = c + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(p..close(), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
