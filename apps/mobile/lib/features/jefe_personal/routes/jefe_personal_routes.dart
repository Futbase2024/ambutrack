import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/routes/route_transitions.dart';
import '../../../core/widgets/layouts/app_bottom_nav.dart';
import '../../perfil/presentation/pages/perfil_page.dart';
import '../presentation/pages/jp_cuadrante_page.dart';
import '../presentation/pages/jp_ficha_personal_page.dart';
import '../presentation/pages/jp_fichajes_page.dart';
import '../presentation/pages/jp_inicio_page.dart';
import '../presentation/pages/jp_plantilla_page.dart';
import '../presentation/pages/jp_solicitudes_page.dart';

/// Pestañas del modo Jefe de Personal, en el mismo orden que [jefePersonalBranches]
const List<AppBottomNavItem> pestanasJefePersonal = <AppBottomNavItem>[
  AppBottomNavItem(icon: Icons.home_outlined, iconActivo: Icons.home_rounded, etiqueta: 'Inicio'),
  AppBottomNavItem(icon: Icons.inbox_outlined, iconActivo: Icons.inbox_rounded, etiqueta: 'Solicitudes'),
  AppBottomNavItem(icon: Icons.groups_outlined, iconActivo: Icons.groups_rounded, etiqueta: 'Plantilla'),
  AppBottomNavItem(
    icon: Icons.calendar_month_outlined,
    iconActivo: Icons.calendar_month_rounded,
    etiqueta: 'Cuadrante',
  ),
  AppBottomNavItem(icon: Icons.person_outline_rounded, iconActivo: Icons.person_rounded, etiqueta: 'Perfil'),
];

/// Raíces de las pestañas del modo Jefe de Personal
const List<String> rutasPestanasJefePersonal = <String>[
  '/jefe-personal',
  '/jefe-personal/solicitudes',
  '/jefe-personal/plantilla',
  '/jefe-personal/cuadrante',
  '/jefe-personal/perfil',
];

/// Ramas del shell del modo Jefe de Personal.
///
/// Las subrutas (detalles) deben usar `parentNavigatorKey: rootKey` para abrirse
/// a pantalla completa, sin la barra inferior.
List<StatefulShellBranch> jefePersonalBranches(GlobalKey<NavigatorState> rootKey) {
  return <StatefulShellBranch>[
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(
          path: '/jefe-personal',
          name: 'jp-inicio',
          builder: (_) => const JpInicioPage(),
          routes: <RouteBase>[
            animatedRoute(
              path: 'fichajes',
              name: 'jp-fichajes',
              parentNavigatorKey: rootKey,
              builder: (_) => const JpFichajesPage(),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(path: '/jefe-personal/solicitudes', name: 'jp-solicitudes', builder: (_) => const JpSolicitudesPage()),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(
          path: '/jefe-personal/plantilla',
          name: 'jp-plantilla',
          builder: (_) => const JpPlantillaPage(),
          routes: <RouteBase>[
            animatedRoute(
              path: 'ficha',
              name: 'jp-ficha-personal',
              parentNavigatorKey: rootKey,
              builder: (GoRouterState state) {
                final Object? extra = state.extra;
                return extra is PersonalEstadoEntity
                    ? JpFichaPersonalPage(personal: extra)
                    : const JpFichaNoDisponiblePage();
              },
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(path: '/jefe-personal/cuadrante', name: 'jp-cuadrante', builder: (_) => const JpCuadrantePage()),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(path: '/jefe-personal/perfil', name: 'jp-perfil', builder: (_) => const PerfilPage()),
      ],
    ),
  ];
}
