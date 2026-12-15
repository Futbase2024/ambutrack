import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:material_ui/material_ui.dart';

/// Ventana horaria que se pinta: de 00:00 del día a 08:00 del siguiente (32 h)
const int kHorasTimeline = 32;

/// Escala horaria (00, 04, 08 ... 28→04 del día siguiente)
class JornadaTimelineEscala extends StatelessWidget {
  const JornadaTimelineEscala({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) => SizedBox(
        height: 16,
        child: Stack(
          children: <Widget>[
            for (int h = 0; h <= kHorasTimeline; h += 4)
              Positioned(
                left: (c.maxWidth * h / kHorasTimeline).clamp(0, c.maxWidth - 18),
                child: Text(
                  (h % 24).toString().padLeft(2, '0'),
                  style: const TextStyle(fontSize: 10, color: AppColors.gray400),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Dos barras: planificado (gris) y real (color) de una jornada
class JornadaTimeline extends StatelessWidget {
  const JornadaTimeline({required this.jornada, this.alto = 8, super.key});

  final JornadaDia jornada;
  final double alto;

  double _pos(DateTime d) {
    final DateTime base = jornada.fecha;
    final double horas = d.difference(base).inMinutes / 60;
    return (horas / kHorasTimeline).clamp(0, 1).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final DateTime ahora = DateTime.now();
    final List<(double, double, Color)> real = <(double, double, Color)>[
      for (final TramoFichaje t in jornada.tramos)
        if (t.inicio != null)
          (
            _pos(t.inicio!),
            _pos(t.fin ?? (jornada.enCursoDesde == t.inicio ? ahora : t.inicio!.add(const Duration(minutes: 20)))),
            t.completo ? AppColors.primary : (jornada.enCursoDesde == t.inicio ? AppColors.success : AppColors.warning),
          ),
    ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final double w = c.maxWidth;
        return SizedBox(
          height: alto * 2 + 4,
          child: Stack(
            children: <Widget>[
              Positioned.fill(child: Container(color: AppColors.gray50)),
              for (final _Linea x in _lineas(w)) Positioned(left: x.left, top: 0, bottom: 0, child: x.widget),
              for (final TurnoTramo t in _plan())
                Positioned(
                  left: w * t.desde,
                  width: (w * (t.hasta - t.desde)).clamp(2, w),
                  top: 0,
                  height: alto,
                  child: const _Barra(color: AppColors.gray300),
                ),
              for (final (double, double, Color) r in real)
                Positioned(
                  left: w * r.$1,
                  width: (w * (r.$2 - r.$1)).clamp(3, w),
                  top: alto + 4,
                  height: alto,
                  child: _Barra(color: r.$3),
                ),
            ],
          ),
        );
      },
    );
  }

  List<TurnoTramo> _plan() => <TurnoTramo>[
    for (final TurnoEntity t in jornada.turnos) TurnoTramo(_pos(t.inicioReal), _pos(t.finReal)),
  ];

  List<_Linea> _lineas(double w) => <_Linea>[
    for (int h = 6; h < kHorasTimeline; h += 6)
      _Linea(w * h / kHorasTimeline, Container(width: 1, color: AppColors.gray100)),
  ];
}

/// Tramo planificado normalizado (0..1)
class TurnoTramo {
  const TurnoTramo(this.desde, this.hasta);

  final double desde;
  final double hasta;
}

class _Linea {
  const _Linea(this.left, this.widget);

  final double left;
  final Widget widget;
}

class _Barra extends StatelessWidget {
  const _Barra({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
    );
  }
}
