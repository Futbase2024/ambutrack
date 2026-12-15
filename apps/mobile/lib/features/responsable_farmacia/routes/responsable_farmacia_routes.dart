import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/routes/route_transitions.dart';
import '../../../core/widgets/layouts/app_bottom_nav.dart';
import '../../its/routes/its_routes.dart';
import '../../perfil/presentation/pages/perfil_page.dart';
import '../presentation/pages/rf_almacen_page.dart';
import '../presentation/pages/rf_flota_page.dart';
import '../presentation/pages/rf_inicio_page.dart';
import '../presentation/pages/rf_solicitudes_page.dart';
import '../presentation/pages/rf_vehiculo_page.dart';

/// Pestaña Solicitudes (de reposición) del modo farmacia
const String rutaSolicitudesFarmacia = '/farmacia/solicitudes';

/// Pestaña Almacén del modo farmacia
const String rutaAlmacenFarmacia = '/farmacia/almacen';

/// Pestaña Flota del modo farmacia (la ficha es `/farmacia/flota/:id`)
const String rutaFlotaFarmacia = '/farmacia/flota';

/// Pestañas del modo Responsable de Farmacia y Material, en el mismo orden que [responsableFarmaciaBranches]
const List<AppBottomNavItem> pestanasResponsableFarmacia = <AppBottomNavItem>[
  AppBottomNavItem(icon: Icons.home_outlined, iconActivo: Icons.home_rounded, etiqueta: 'Inicio'),
  AppBottomNavItem(icon: Icons.assignment_outlined, iconActivo: Icons.assignment_rounded, etiqueta: 'Solicitudes'),
  AppBottomNavItem(icon: Icons.inventory_2_outlined, iconActivo: Icons.inventory_2_rounded, etiqueta: 'Almacén'),
  AppBottomNavItem(icon: Icons.airport_shuttle_outlined, iconActivo: Icons.airport_shuttle_rounded, etiqueta: 'Flota'),
  AppBottomNavItem(icon: Icons.person_outline_rounded, iconActivo: Icons.person_rounded, etiqueta: 'Perfil'),
];

/// Raíces de las pestañas del modo Responsable de Farmacia y Material
const List<String> rutasPestanasResponsableFarmacia = <String>[
  '/farmacia',
  rutaSolicitudesFarmacia,
  rutaAlmacenFarmacia,
  rutaFlotaFarmacia,
  '/farmacia/perfil',
];

/// Ramas del shell del modo Responsable de Farmacia y Material.
///
/// Las subrutas (ficha de vehículo, ITS) usan `parentNavigatorKey: rootKey` para abrirse
/// a pantalla completa, sin la barra inferior.
List<StatefulShellBranch> responsableFarmaciaBranches(GlobalKey<NavigatorState> rootKey) {
  return <StatefulShellBranch>[
    StatefulShellBranch(
      routes: <RouteBase>[tabRoute(path: '/farmacia', name: 'rf-inicio', builder: (_) => const RfInicioPage())],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(path: rutaSolicitudesFarmacia, name: 'rf-solicitudes', builder: (_) => const RfSolicitudesPage()),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(path: rutaAlmacenFarmacia, name: 'rf-almacen', builder: (_) => const RfAlmacenPage()),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[
        tabRoute(
          path: rutaFlotaFarmacia,
          name: 'rf-flota',
          builder: (_) => const RfFlotaPage(),
          routes: <RouteBase>[
            // Antes de ':id' para que "its" no se interprete como ID de vehículo
            itsRoute(rootKey: rootKey, rutaIts: rutaItsFarmacia, prefijo: 'rf'),
            animatedRoute(
              parentNavigatorKey: rootKey,
              path: ':id',
              name: 'rf-vehiculo',
              builder: (GoRouterState state) => RfVehiculoPage(vehiculoId: state.pathParameters['id']!),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: <RouteBase>[tabRoute(path: '/farmacia/perfil', name: 'rf-perfil', builder: (_) => const PerfilPage())],
    ),
  ];
}
