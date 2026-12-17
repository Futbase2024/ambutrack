import 'package:go_router/go_router.dart';

import '../../../core/config/routes/route_transitions.dart';
import '../presentation/pages/taller_orden_detalle_page.dart';
import '../presentation/pages/taller_ordenes_page.dart';
import '../presentation/utils/taller_formato.dart';

/// Órdenes de reparación a pantalla completa (`/taller/ordenes` y `/taller/ordenes/:id`).
///
/// Son rutas de primer nivel porque las abren el jefe de mantenimiento, el mecánico y las
/// notificaciones push; la base de datos (RLS) decide qué puede ver cada uno.
GoRoute tallerOrdenesRoute() {
  return animatedRoute(
    path: rutaOrdenesTaller,
    name: 'taller-ordenes',
    builder: (GoRouterState state) => TallerOrdenesPage(
      segmento: SegmentoOrdenes.values.asNameMap()[state.uri.queryParameters['segmento']],
      soloMias: state.uri.queryParameters['mias'] == '1',
    ),
    routes: <RouteBase>[
      animatedRoute(
        path: ':id',
        name: 'taller-orden-detalle',
        builder: (GoRouterState state) => TallerOrdenDetallePage(ordenId: state.pathParameters['id']!),
      ),
    ],
  );
}
