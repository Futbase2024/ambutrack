import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'jefatura_routes.dart';
import 'shell_routes.dart';

/// `true` si [ruta] es la raíz de una pestaña de la barra inferior
bool esRutaPestana(String ruta) => rutasPestanas.contains(ruta) || rutasPestanasJefatura.contains(ruta);

/// Navegación que respeta la barra inferior
///
/// Las raíces de pestaña se abren con `go` (cambian de pestaña); el resto se
/// apila con `push`. Hacer `push` de una pestaña duplicaría el shell.
extension NavegacionContext on BuildContext {
  void abrirRuta(String ruta, {Object? extra}) {
    if (esRutaPestana(ruta)) {
      go(ruta);
    } else {
      push<void>(ruta, extra: extra);
    }
  }
}

/// Igual que [NavegacionContext] pero desde el [GoRouter] (sin contexto)
extension NavegacionRouter on GoRouter {
  void abrirRuta(String ruta) {
    if (esRutaPestana(ruta)) {
      go(ruta);
    } else {
      push<void>(ruta);
    }
  }
}
