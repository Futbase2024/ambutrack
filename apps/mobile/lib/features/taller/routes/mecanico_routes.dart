import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/routes/route_transitions.dart';
import '../../../core/widgets/layouts/app_bottom_nav.dart';
import '../../jefe_mantenimiento/presentation/pages/jm_incidencia_detalle_page.dart';
import '../../jefe_mantenimiento/presentation/pages/jm_incidencias_page.dart';
import '../../perfil/presentation/pages/perfil_page.dart';
import '../presentation/pages/mecanico_inicio_page.dart';
import '../presentation/pages/taller_ordenes_page.dart';

/// Raíz de la lista de averías del modo Mecánico (la ficha es `<raíz>/<id>`)
const String rutaAveriasMecanico = '/mecanico/averias';

/// Pestañas del modo Mecánico, en el mismo orden que [mecanicoBranches]
const List<AppBottomNavItem> pestanasMecanico = <AppBottomNavItem>[
  AppBottomNavItem(icon: Icons.home_outlined, iconActivo: Icons.home_rounded, etiqueta: 'Inicio'),
  AppBottomNavItem(icon: Icons.build_outlined, iconActivo: Icons.build_rounded, etiqueta: 'Órdenes'),
  AppBottomNavItem(icon: Icons.report_problem_outlined, iconActivo: Icons.report_problem_rounded, etiqueta: 'Averías'),
  AppBottomNavItem(icon: Icons.person_outline_rounded, iconActivo: Icons.person_rounded, etiqueta: 'Perfil'),
];

/// Raíces de las pestañas del modo Mecánico
const List<String> rutasPestanasMecanico = <String>[
  '/mecanico',
  '/mecanico/ordenes',
  rutaAveriasMecanico,
  '/mecanico/perfil',
];

/// Ramas del shell del modo Mecánico. La ficha de una orden es la común (`/taller/ordenes/:id`).
List<StatefulShellBranch> mecanicoBranches(GlobalKey<NavigatorState> rootKey) {
  return <StatefulShellBranch>[
    StatefulShellBranch(
      routes: <RouteBase>[tabRoute(path: '/mecanico', name: 'mec-inicio', builder: (_) => const MecanicoInicioPage())],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(
          path: '/mecanico/ordenes',
          name: 'mec-ordenes',
          builder: (_) => const TallerOrdenesPage(embebida: true, soloMias: true),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(
          path: rutaAveriasMecanico,
          name: 'mec-averias',
          builder: (_) => const JmIncidenciasPage(rutaDetalle: rutaAveriasMecanico),
          routes: <RouteBase>[
            animatedRoute(
              parentNavigatorKey: rootKey,
              path: ':id',
              name: 'mec-averia-detalle',
              builder: (GoRouterState state) =>
                  JmIncidenciaDetallePage(incidenciaId: state.pathParameters['id']!, esMecanico: true),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[tabRoute(path: '/mecanico/perfil', name: 'mec-perfil', builder: (_) => const PerfilPage())],
    ),
  ];
}
