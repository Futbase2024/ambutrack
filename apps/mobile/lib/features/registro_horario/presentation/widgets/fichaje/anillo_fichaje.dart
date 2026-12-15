import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Anillo de 212 px con el progreso de la jornada y el botón en el centro
class AnilloFichaje extends StatelessWidget {
  const AnilloFichaje({super.key, required this.child, this.progreso, this.color = AppColors.success});

  final Widget child;

  /// 0..1; null o 0 deja solo la pista gris
  final double? progreso;
  final Color color;

  static const double tamano = 212;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: tamano,
      child: CustomPaint(
        painter: _AnilloPainter(progreso: progreso ?? 0, color: color),
        child: Center(child: child),
      ),
    );
  }
}

class _AnilloPainter extends CustomPainter {
  const _AnilloPainter({required this.progreso, required this.color});

  final double progreso;
  final Color color;

  static const double _grosor = 8;
  static const double _radio = 98;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset centro = size.center(Offset.zero);
    final Paint pista = Paint()
      ..color = AppColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = _grosor;
    canvas.drawCircle(centro, _radio, pista);

    if (progreso <= 0) {
      return;
    }
    final Paint arco = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _grosor
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: centro, radius: _radio),
      -math.pi / 2,
      2 * math.pi * progreso.clamp(0, 1),
      false,
      arco,
    );
  }

  @override
  bool shouldRepaint(_AnilloPainter old) => old.progreso != progreso || old.color != color;
}

/// Botón circular de 180 px: FICHAR ENTRADA (verde) / FICHAR SALIDA (rojo)
class BotonFichajeCircular extends StatefulWidget {
  const BotonFichajeCircular({super.key, required this.enTurno, required this.ubicando, required this.onTap});

  final bool enTurno;

  /// Buscando GPS: gris con indicador y sin acción
  final bool ubicando;
  final VoidCallback onTap;

  @override
  State<BotonFichajeCircular> createState() => _BotonFichajeCircularState();
}

class _BotonFichajeCircularState extends State<BotonFichajeCircular> {
  bool _pulsado = false;

  @override
  Widget build(BuildContext context) {
    final Color color = widget.ubicando
        ? AppColors.gray400
        : widget.enTurno
            ? AppColors.emergency
            : AppColors.success;
    final String texto = widget.enTurno ? 'FICHAR SALIDA' : 'FICHAR ENTRADA';

    return Semantics(
      button: true,
      label: widget.ubicando ? 'Obteniendo ubicación' : texto,
      child: AnimatedScale(
        scale: _pulsado ? 0.98 : 1,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 180,
          height: 180,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: <BoxShadow>[
              BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.ubicando ? null : widget.onTap,
              onHighlightChanged: (bool v) => setState(() => _pulsado = v),
              child: _ContenidoBoton(ubicando: widget.ubicando, enTurno: widget.enTurno, texto: texto),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContenidoBoton extends StatelessWidget {
  const _ContenidoBoton({required this.ubicando, required this.enTurno, required this.texto});

  final bool ubicando;
  final bool enTurno;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (ubicando)
          const SizedBox.square(
            dimension: 32,
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
          )
        else
          Icon(enTurno ? Icons.logout_rounded : Icons.login_rounded, size: 32, color: Colors.white),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            ubicando ? 'UBICANDO…' : texto,
            textAlign: TextAlign.center,
            style: AppTextStyles.subtitle.copyWith(color: Colors.white, height: 20 / 16),
          ),
        ),
      ],
    );
  }
}
