import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/layouts/app_shell.dart';
import 'general_routes.dart';
import 'servicios_routes.dart';
import 'tramites_routes.dart';
import 'vehiculo_routes.dart';

/// Pestañas de la barra inferior, en el mismo orden que [appShellRoute]
const List<String> rutasPestanas = <String>['/', '/servicios', '/vehiculo', '/tramites', '/perfil'];

/// Shell con barra inferior de 5 pestañas
///
/// Cada pestaña conserva su propia pila. Las subrutas (detalles, caducidades…)
/// se abren en [rootKey], a pantalla completa y sin la barra.
StatefulShellRoute appShellRoute(GlobalKey<NavigatorState> rootKey) {
  return StatefulShellRoute.indexedStack(
    builder: (BuildContext context, GoRouterState state, StatefulNavigationShell shell) {
      return AppShell(navigationShell: shell);
    },
    branches: <StatefulShellBranch>[
      StatefulShellBranch(routes: <RouteBase>[homeRoute()]),
      StatefulShellBranch(routes: <RouteBase>[serviciosRoute(rootKey)]),
      StatefulShellBranch(routes: <RouteBase>[vehiculoRoute(rootKey)]),
      StatefulShellBranch(routes: <RouteBase>[tramitesRoute(rootKey)]),
      StatefulShellBranch(routes: <RouteBase>[perfilRoute()]),
    ],
  );
}
