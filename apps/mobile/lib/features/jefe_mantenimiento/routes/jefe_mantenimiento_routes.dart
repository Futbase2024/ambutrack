import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/routes/route_transitions.dart';
import '../../../core/widgets/layouts/app_bottom_nav.dart';
import '../../its/routes/its_routes.dart';
import '../../perfil/presentation/pages/perfil_page.dart';
import '../presentation/cubit/jm_flota_cubit.dart';
import '../presentation/pages/jm_flota_page.dart';
import '../presentation/pages/jm_incidencia_detalle_page.dart';
import '../presentation/pages/jm_incidencias_page.dart';
import '../presentation/pages/jm_inicio_page.dart';
import '../presentation/pages/jm_planificar_page.dart';
import '../presentation/pages/jm_vehiculo_detalle_page.dart';
import '../presentation/pages/jm_vencimientos_page.dart';

/// Pestañas del modo Jefe de Mantenimiento, en el mismo orden que [jefeMantenimientoBranches]
const List<AppBottomNavItem> pestanasJefeMantenimiento = <AppBottomNavItem>[
  AppBottomNavItem(icon: Icons.home_outlined, iconActivo: Icons.home_rounded, etiqueta: 'Inicio'),
  AppBottomNavItem(
    icon: Icons.report_problem_outlined,
    iconActivo: Icons.report_problem_rounded,
    etiqueta: 'Incidencias',
  ),
  AppBottomNavItem(icon: Icons.airport_shuttle_outlined, iconActivo: Icons.airport_shuttle_rounded, etiqueta: 'Flota'),
  AppBottomNavItem(icon: Icons.person_outline_rounded, iconActivo: Icons.person_rounded, etiqueta: 'Perfil'),
];

/// Ruta de la pantalla "Planificar mantenimiento" (a pantalla completa)
const String rutaPlanificarMantenimiento = '/jefe-mantenimiento/flota/planificar';

/// Ruta de la lista completa de vencimientos (a pantalla completa)
const String rutaVencimientosMantenimiento = '/jefe-mantenimiento/vencimientos';

/// Raíces de las pestañas del modo Jefe de Mantenimiento
const List<String> rutasPestanasJefeMantenimiento = <String>[
  '/jefe-mantenimiento',
  '/jefe-mantenimiento/incidencias',
  '/jefe-mantenimiento/flota',
  '/jefe-mantenimiento/perfil',
];

/// Ramas del shell del modo Jefe de Mantenimiento.
///
/// Las subrutas (detalles) deben usar `parentNavigatorKey: rootKey` para abrirse
/// a pantalla completa, sin la barra inferior.
List<StatefulShellBranch> jefeMantenimientoBranches(GlobalKey<NavigatorState> rootKey) {
  return <StatefulShellBranch>[
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(
          path: '/jefe-mantenimiento',
          name: 'jm-inicio',
          builder: (_) => const JmInicioPage(),
          routes: <RouteBase>[
            animatedRoute(
              parentNavigatorKey: rootKey,
              path: 'vencimientos',
              name: 'jm-vencimientos',
              builder: (GoRouterState state) {
                final Object? extra = state.extra;
                return JmVencimientosPage(abrirId: extra is String ? extra : null);
              },
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(
          path: '/jefe-mantenimiento/incidencias',
          name: 'jm-incidencias',
          builder: (_) => const JmIncidenciasPage(),
          routes: <RouteBase>[
            animatedRoute(
              parentNavigatorKey: rootKey,
              path: ':id',
              name: 'jm-incidencia-detalle',
              builder: (GoRouterState state) => JmIncidenciaDetallePage(incidenciaId: state.pathParameters['id']!),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(
          path: '/jefe-mantenimiento/flota',
          name: 'jm-flota',
          builder: (GoRouterState state) => JmFlotaPage(
            filtro: FiltroFlota.values.asNameMap()[state.uri.queryParameters['estado']],
            marca: state.uri.queryParameters['t'],
          ),
          routes: <RouteBase>[
            // Antes de ':id' para que "planificar" e "its" no se interpreten como ID de vehículo
            animatedRoute(
              parentNavigatorKey: rootKey,
              path: 'planificar',
              name: 'jm-planificar',
              builder: (_) => const JmPlanificarPage(),
            ),
            itsRoute(rootKey: rootKey, rutaIts: rutaItsJefeMantenimiento, prefijo: 'jm'),
            animatedRoute(
              parentNavigatorKey: rootKey,
              path: ':id',
              name: 'jm-vehiculo-detalle',
              builder: (GoRouterState state) => JmVehiculoDetallePage(vehiculoId: state.pathParameters['id']!),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(path: '/jefe-mantenimiento/perfil', name: 'jm-perfil', builder: (_) => const PerfilPage()),
      ],
    ),
  ];
}
