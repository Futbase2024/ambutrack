import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../features/jefe_mantenimiento/routes/jefe_mantenimiento_routes.dart';
import '../../../features/jefe_personal/routes/jefe_personal_routes.dart';
import '../../../features/jefe_trafico/routes/jefe_trafico_routes.dart';
import '../../../features/responsable_farmacia/routes/responsable_farmacia_routes.dart';
import '../../di/injection.dart';
import '../../services/preferencias_dispositivo_service.dart';
import '../../utils/modo_app.dart';
import '../../widgets/layouts/jefatura_shell.dart';

/// Raíces de pestaña de todos los modos de jefatura
const List<String> rutasPestanasJefatura = <String>[
  ...rutasPestanasJefePersonal,
  ...rutasPestanasJefeMantenimiento,
  ...rutasPestanasResponsableFarmacia,
  ...rutasPestanasJefeTrafico,
];

/// Shell del modo Jefe de Personal (`/jefe-personal/...`)
StatefulShellRoute jefePersonalShellRoute(GlobalKey<NavigatorState> rootKey) {
  return StatefulShellRoute.indexedStack(
    builder: (BuildContext context, GoRouterState state, StatefulNavigationShell shell) {
      return JefaturaShell(navigationShell: shell, items: pestanasJefePersonal);
    },
    branches: jefePersonalBranches(rootKey),
  );
}

/// Shell del modo Jefe de Mantenimiento (`/jefe-mantenimiento/...`)
StatefulShellRoute jefeMantenimientoShellRoute(GlobalKey<NavigatorState> rootKey) {
  return StatefulShellRoute.indexedStack(
    builder: (BuildContext context, GoRouterState state, StatefulNavigationShell shell) {
      return JefaturaShell(navigationShell: shell, items: pestanasJefeMantenimiento);
    },
    branches: jefeMantenimientoBranches(rootKey),
  );
}

/// Shell del modo Responsable de Farmacia y Material (`/farmacia/...`)
StatefulShellRoute responsableFarmaciaShellRoute(GlobalKey<NavigatorState> rootKey) {
  return StatefulShellRoute.indexedStack(
    builder: (BuildContext context, GoRouterState state, StatefulNavigationShell shell) {
      return JefaturaShell(navigationShell: shell, items: pestanasResponsableFarmacia);
    },
    branches: responsableFarmaciaBranches(rootKey),
  );
}

/// Shell del modo Tráfico (`/trafico/...`)
StatefulShellRoute jefeTraficoShellRoute(GlobalKey<NavigatorState> rootKey) {
  return StatefulShellRoute.indexedStack(
    builder: (BuildContext context, GoRouterState state, StatefulNavigationShell shell) {
      return JefaturaShell(navigationShell: shell, items: pestanasJefeTrafico);
    },
    branches: jefeTraficoBranches(rootKey),
  );
}

/// Ruta de entrada tras el login: el último modo que usó [userId] si aún tiene el rol
String rutaInicialDeUsuario(String userId, Iterable<String> roles) {
  final String? guardado = getIt<PreferenciasDispositivoService>().ultimoModo(userId);
  final ModoApp? modo = ModoApp.values.where((ModoApp m) => m.name == guardado).firstOrNull;
  if (modo == null || !modo.permitidoPara(roles)) {
    return ModoApp.operativo.ruta;
  }
  debugPrint('🔁 [Router] Recuperando último modo: ${modo.name}');
  return modo.ruta;
}

/// Redirección a "Mi turno" si [ruta] es de un modo al que [roles] no dan acceso
String? redireccionModo(String ruta, Iterable<String> roles) {
  final ModoApp modo = ModoApp.deRuta(ruta);
  if (modo.permitidoPara(roles)) {
    return null;
  }
  debugPrint('🔒 [Router] Sin rol para el modo ${modo.name}: redirigiendo a /');
  return ModoApp.operativo.ruta;
}
