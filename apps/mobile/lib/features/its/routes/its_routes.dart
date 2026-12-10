import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/routes/route_transitions.dart';
import '../../../core/utils/modo_app.dart';
import '../presentation/pages/its_flota_page.dart';
import '../presentation/pages/its_vehiculo_page.dart';

/// `entidad_tipo` de las alertas de vencimiento de ITS (notificación tipo `alerta`)
const String entidadTipoIts = 'its';

/// Lista de ITS en el modo Jefe de Mantenimiento
const String rutaItsJefeMantenimiento = '/jefe-mantenimiento/flota/its';

/// Lista de ITS en el modo Responsable de Farmacia y Material
const String rutaItsFarmacia = '/farmacia/flota/its';

/// Subruta `its` (lista) e `its/:vehiculoId` (detalle) bajo la pestaña Flota de un modo.
///
/// Se abren a pantalla completa ([rootKey]). Debe declararse antes de la subruta `:id` de la flota.
GoRoute itsRoute({required GlobalKey<NavigatorState> rootKey, required String rutaIts, required String prefijo}) {
  return animatedRoute(
    parentNavigatorKey: rootKey,
    path: 'its',
    name: '$prefijo-its',
    builder: (_) => ItsFlotaPage(rutaBase: rutaIts),
    routes: <RouteBase>[
      animatedRoute(
        parentNavigatorKey: rootKey,
        path: ':vehiculoId',
        name: '$prefijo-its-vehiculo',
        builder: (GoRouterState state) => ItsVehiculoPage(vehiculoId: state.pathParameters['vehiculoId']!),
      ),
    ],
  );
}

/// Lista de ITS a la que llevar un aviso: la del modo actual si es uno de los dos que gestionan ITS;
/// si no, la de farmacia o la de mantenimiento según los roles del usuario
String rutaItsPara(Iterable<String> roles, {String? rutaActual}) {
  final ModoApp actual = ModoApp.deRuta(rutaActual ?? '');
  if (actual == ModoApp.jefeMantenimiento) {
    return rutaItsJefeMantenimiento;
  }
  if (actual == ModoApp.responsableFarmacia || ModoApp.responsableFarmacia.permitidoPara(roles)) {
    return rutaItsFarmacia;
  }
  return rutaItsJefeMantenimiento;
}
