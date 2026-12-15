import 'package:material_ui/material_ui.dart';

/// Cierra el teclado al tocar cualquier zona de la pantalla que no sea
/// un elemento interactivo (botón, campo de texto, etc.).
///
/// En iOS el teclado no tiene botón para ocultarse y Flutter no quita el foco
/// al tocar fuera del campo, así que se aplica de forma global en `App.builder`.
/// Los botones y campos ganan el gesto (están más profundos en el árbol), por lo
/// que este detector solo actúa al tocar zonas vacías.
class CerrarTecladoAlTocarFuera extends StatelessWidget {
  const CerrarTecladoAlTocarFuera({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: child,
    );
  }
}
