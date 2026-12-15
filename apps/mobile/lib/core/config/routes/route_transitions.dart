import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Construye el widget de una ruta a partir de su estado
typedef RouteChildBuilder = Widget Function(GoRouterState state);

/// Crea una [GoRoute] con la transición estándar de la app
///
/// [parentNavigatorKey] permite abrir la ruta en el navegador raíz (pantalla
/// completa, sin la barra inferior) aunque cuelgue de una pestaña.
GoRoute animatedRoute({
  required String path,
  required String name,
  required RouteChildBuilder builder,
  List<RouteBase> routes = const <RouteBase>[],
  GlobalKey<NavigatorState>? parentNavigatorKey,
}) {
  return GoRoute(
    path: path,
    name: name,
    parentNavigatorKey: parentNavigatorKey,
    pageBuilder: (BuildContext context, GoRouterState state) {
      return buildPageWithTransition(
        context: context,
        state: state,
        child: builder(state),
      );
    },
    routes: routes,
  );
}

/// Ruta raíz de una pestaña de la barra inferior: cambia sin animación
GoRoute tabRoute({
  required String path,
  required String name,
  required RouteChildBuilder builder,
  List<RouteBase> routes = const <RouteBase>[],
}) {
  return GoRoute(
    path: path,
    name: name,
    pageBuilder: (BuildContext context, GoRouterState state) {
      return NoTransitionPage<void>(key: state.pageKey, child: builder(state));
    },
    routes: routes,
  );
}

/// Construye una página con transición suave
CustomTransitionPage<void> buildPageWithTransition({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // Transición de slide lateral desde la derecha con curva suave
      const begin = Offset(0.25, 0);
      const end = Offset.zero;

      final slideTween = Tween(begin: begin, end: end).chain(
        CurveTween(curve: Curves.easeOutCubic),
      );

      final fadeTween = Tween<double>(begin: 0.0, end: 1.0).chain(
        CurveTween(curve: Curves.easeIn),
      );

      return FadeTransition(
        opacity: animation.drive(fadeTween),
        child: SlideTransition(
          position: animation.drive(slideTween),
          child: child,
        ),
      );
    },
    transitionDuration: const Duration(milliseconds: 350),
    reverseTransitionDuration: const Duration(milliseconds: 300),
  );
}

/// Helper para convertir un Stream en un Listenable
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
          (_) => notifyListeners(),
        );
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
