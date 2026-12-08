import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../features/tramites/presentation/pages/tramite_detalle_page.dart';
import '../../../features/tramites/presentation/pages/tramites_page.dart';
import 'route_transitions.dart';

/// Trámites (Vacaciones y Ausencias) con sus detalles
GoRoute tramitesRoute(GlobalKey<NavigatorState> rootKey) => tabRoute(
      path: '/tramites',
      name: 'tramites',
      builder: (_) => const TramitesPage(),
      routes: <RouteBase>[
        // Detalle de vacación
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'vacacion/:id',
          name: 'tramite-vacacion-detalle',
          builder: (GoRouterState state) {
            final vacacion = state.extra as VacacionesEntity;
            return TramiteDetallePage.vacacion(vacacion: vacacion);
          },
        ),
        // Detalle de ausencia
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'ausencia/:id',
          name: 'tramite-ausencia-detalle',
          builder: (GoRouterState state) {
            final Map<String, dynamic> extra = state.extra as Map<String, dynamic>;
            final ausencia = extra['ausencia'] as AusenciaEntity;
            final tipoAusencia = extra['tipo'] as TipoAusenciaEntity;
            return TramiteDetallePage.ausencia(
              ausencia: ausencia,
              tipoAusencia: tipoAusencia,
            );
          },
        ),
      ],
    );
