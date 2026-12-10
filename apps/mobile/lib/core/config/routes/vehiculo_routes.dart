import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../features/caducidades/presentation/pages/caducidades_page.dart';
import '../../../features/caducidades/presentation/pages/mis_solicitudes_page.dart';
import '../../../features/equipamiento/presentation/pages/equipamiento_page.dart';
import '../../../features/oxigeno/presentation/pages/oxigeno_page.dart';
import '../../../features/pedido_material/presentation/pages/pedido_material_page.dart';
import '../../../features/vehiculo/presentation/pages/historial/historial_page.dart';
import '../../../features/vehiculo/presentation/pages/incidencias/reportar_incidencia_page.dart';
import '../../../features/vehiculo/presentation/pages/vehiculo_page.dart';
import 'route_transitions.dart';

/// Vehículo con incidencias, equipamiento, caducidades e historial
GoRoute vehiculoRoute(GlobalKey<NavigatorState> rootKey) => tabRoute(
      path: '/vehiculo',
      name: 'vehiculo',
      builder: (_) => const VehiculoPage(),
      routes: <RouteBase>[
        // Reportar incidencia
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'reportar-incidencia',
          name: 'reportar-incidencia',
          builder: (_) => const ReportarIncidenciaPage(),
        ),
        // Equipamiento (dotación por plantilla)
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'equipamiento',
          name: 'equipamiento',
          builder: (_) => const EquipamientoPage(),
        ),
        // Caducidades
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'caducidades',
          name: 'caducidades',
          builder: (_) => const CaducidadesPage(),
          routes: <RouteBase>[
            // Mis solicitudes de reposición
            animatedRoute(
              parentNavigatorKey: rootKey,
              path: 'solicitudes',
              name: 'caducidades-solicitudes',
              builder: (_) => const MisSolicitudesPage(),
            ),
          ],
        ),
        // Pedido de material (varios productos)
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'pedir-material',
          name: 'pedir-material',
          builder: (_) => const PedidoMaterialPage(),
        ),
        // Nivel de las botellas de oxígeno
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'oxigeno',
          name: 'oxigeno',
          builder: (_) => const OxigenoPage(),
        ),
        // Mis solicitudes de reposición (desde Mi vehículo o Pedir material)
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'solicitudes',
          name: 'vehiculo-solicitudes',
          builder: (_) => const MisSolicitudesPage(),
        ),
        // Historial
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'historial',
          name: 'historial',
          builder: (_) => const HistorialPage(),
        ),
      ],
    );
