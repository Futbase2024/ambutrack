import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// [arriba] ocupa lo que sobra; [abajo] mide [altura] y se cambia
/// arrastrando el separador (se avisa con [onAltura] al soltar)
class PlanificarPanelInferior extends StatefulWidget {
  const PlanificarPanelInferior({
    required this.arriba,
    required this.abajo,
    required this.altura,
    required this.onAltura,
    super.key,
  });

  final Widget arriba;
  final Widget abajo;
  final double altura;
  final ValueChanged<double> onAltura;

  static const double alturaMinima = 110;

  @override
  State<PlanificarPanelInferior> createState() => _PlanificarPanelInferiorState();
}

class _PlanificarPanelInferiorState extends State<PlanificarPanelInferior> {
  /// Altura mientras se arrastra (null = la de la página)
  double? _arrastrando;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        // El panel nunca se come más del 60% ni deja la rejilla sin sitio
        final double maxima = (c.maxHeight * 0.6).clamp(PlanificarPanelInferior.alturaMinima, double.infinity);
        final double altura = (_arrastrando ?? widget.altura).clamp(PlanificarPanelInferior.alturaMinima, maxima);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(child: widget.arriba),
            _Separador(
              onDrag: (double dy) => setState(() => _arrastrando = ((_arrastrando ?? altura) - dy).clamp(
                PlanificarPanelInferior.alturaMinima,
                maxima,
              )),
              onEnd: () {
                final double? h = _arrastrando;
                setState(() => _arrastrando = null);
                if (h != null) {
                  widget.onAltura(h);
                }
              },
            ),
            SizedBox(height: altura, child: widget.abajo),
          ],
        );
      },
    );
  }
}

/// Franja de 8 px con asa: arrastrar en vertical cambia la altura del panel
class _Separador extends StatefulWidget {
  const _Separador({required this.onDrag, required this.onEnd});

  final ValueChanged<double> onDrag;
  final VoidCallback onEnd;

  @override
  State<_Separador> createState() => _SeparadorState();
}

class _SeparadorState extends State<_Separador> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeRow,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (DragUpdateDetails d) => widget.onDrag(d.delta.dy),
        onVerticalDragEnd: (_) => widget.onEnd(),
        child: SizedBox(
          height: 8,
          child: Center(
            child: Container(
              width: 48,
              height: 3,
              decoration: BoxDecoration(
                color: _hover ? AppColors.primary : AppColors.gray300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
