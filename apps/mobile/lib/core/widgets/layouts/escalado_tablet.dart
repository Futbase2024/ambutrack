import 'package:material_ui/material_ui.dart';

/// Escala toda la app en tablet para que se vea como en móvil, pero más grande
///
/// Las pantallas están diseñadas para móvil: en tablet ocupaban todo el ancho
/// con textos, iconos y tarjetas diminutos. Aquí se maqueta la app con un
/// tamaño lógico más pequeño ([anchoBase] en el lado corto) y se amplía de
/// forma proporcional hasta llenar la pantalla, en vertical y en horizontal.
///
/// En móvil (lado corto < [anchoBase]) no hace nada.
class EscaladoTablet extends StatelessWidget {
  const EscaladoTablet({
    super.key,
    required this.child,
    this.anchoBase = 600,
    this.escalaMaxima = 1.5,
  });

  final Widget child;

  /// Lado corto lógico con el que se maqueta la app en tablet
  final double anchoBase;

  /// Límite de ampliación para tablets muy grandes
  final double escalaMaxima;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mq = MediaQuery.of(context);
    final double escala = (mq.size.shortestSide / anchoBase).clamp(1.0, escalaMaxima);
    if (escala <= 1.0) {
      return child;
    }

    final Size tamanoLogico = mq.size / escala;
    final MediaQueryData mqEscalada = mq.copyWith(
      size: tamanoLogico,
      devicePixelRatio: mq.devicePixelRatio * escala,
      padding: mq.padding / escala,
      viewPadding: mq.viewPadding / escala,
      viewInsets: mq.viewInsets / escala,
      systemGestureInsets: mq.systemGestureInsets / escala,
    );

    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.fill,
        alignment: Alignment.topLeft,
        child: SizedBox.fromSize(
          size: tamanoLogico,
          child: MediaQuery(data: mqEscalada, child: child),
        ),
      ),
    );
  }
}
