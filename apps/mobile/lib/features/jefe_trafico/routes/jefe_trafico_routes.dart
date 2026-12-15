import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/routes/route_transitions.dart';
import '../../../core/widgets/layouts/app_bottom_nav.dart';
import '../../perfil/presentation/pages/perfil_page.dart';
import '../presentation/pages/jt_flota_page.dart';
import '../presentation/pages/jt_incidencias_page.dart';
import '../presentation/pages/jt_inicio_page.dart';
import '../presentation/pages/jt_traslado_detalle_page.dart';
import '../presentation/pages/jt_traslados_page.dart';
import 'jt_rutas.dart';

/// Pestañas del modo Tráfico, en el mismo orden que [jefeTraficoBranches]
const List<AppBottomNavItem> pestanasJefeTrafico = <AppBottomNavItem>[
  AppBottomNavItem(icon: Icons.home_outlined, iconActivo: Icons.home_rounded, etiqueta: 'Inicio'),
  AppBottomNavItem(icon: Icons.alt_route_outlined, iconActivo: Icons.alt_route_rounded, etiqueta: 'Traslados'),
  AppBottomNavItem(icon: Icons.airport_shuttle_outlined, iconActivo: Icons.airport_shuttle_rounded, etiqueta: 'Flota'),
  AppBottomNavItem(
    icon: Icons.report_problem_outlined,
    iconActivo: Icons.report_problem_rounded,
    etiqueta: 'Incidencias',
  ),
  AppBottomNavItem(icon: Icons.person_outline_rounded, iconActivo: Icons.person_rounded, etiqueta: 'Perfil'),
];

/// Raíces de las pestañas del modo Tráfico
const List<String> rutasPestanasJefeTrafico = <String>[
  JtRutas.inicio,
  JtRutas.traslados,
  JtRutas.flota,
  JtRutas.incidencias,
  JtRutas.perfil,
];

/// Ramas del shell del modo Tráfico.
///
/// La ficha del traslado usa `parentNavigatorKey: rootKey` para abrirse a
/// pantalla completa, sin la barra inferior.
List<StatefulShellBranch> jefeTraficoBranches(GlobalKey<NavigatorState> rootKey) {
  return <StatefulShellBranch>[
    StatefulShellBranch(
      routes: <RouteBase>[tabRoute(path: JtRutas.inicio, name: 'jt-inicio', builder: (_) => const JtInicioPage())],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(
          path: JtRutas.traslados,
          name: 'jt-traslados',
          builder: (_) => const JtTrasladosPage(),
          routes: <RouteBase>[
            animatedRoute(
              parentNavigatorKey: rootKey,
              path: ':id',
              name: 'jt-traslado-detalle',
              builder: (GoRouterState state) => JtTrasladoDetallePage(trasladoId: state.pathParameters['id']!),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[tabRoute(path: JtRutas.flota, name: 'jt-flota', builder: (_) => const JtFlotaPage())],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(path: JtRutas.incidencias, name: 'jt-incidencias', builder: (_) => const JtIncidenciasPage()),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[tabRoute(path: JtRutas.perfil, name: 'jt-perfil', builder: (_) => const PerfilPage())],
    ),
  ];
}
