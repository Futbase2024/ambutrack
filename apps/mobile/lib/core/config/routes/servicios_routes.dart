import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../features/consumo_material/presentation/pages/consumo_material_page.dart';
import '../../../features/encuesta_satisfaccion/presentation/pages/encuesta_satisfaccion_page.dart';
import '../../../features/servicios/presentation/pages/servicios_historico_page.dart';
import '../../../features/servicios/presentation/pages/ruta_compartida_page.dart';
import '../../../features/servicios/presentation/pages/servicios_page.dart';
import '../../../features/servicios/presentation/pages/traslado_detalle_page.dart';
import 'route_transitions.dart';

/// Servicios/Traslados con histórico y detalle
GoRoute serviciosRoute(GlobalKey<NavigatorState> rootKey) => tabRoute(
      path: '/servicios',
      name: 'servicios',
      builder: (_) => const ServiciosPage(),
      routes: <RouteBase>[
        // Histórico de servicios
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'historico',
          name: 'servicios-historico',
          builder: (_) => const ServiciosHistoricoPage(),
        ),
        // Ruta compartida completa: mapa + paradas en orden (extra: día, null = hoy)
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: 'ruta',
          name: 'servicios-ruta',
          builder: (GoRouterState state) {
            final Object? extra = state.extra;
            return RutaCompartidaPage(dia: extra is DateTime ? extra : null);
          },
        ),
        // Detalle de traslado
        animatedRoute(
          parentNavigatorKey: rootKey,
          path: ':id',
          name: 'traslado-detalle',
          builder: (GoRouterState state) {
            final String idTraslado = state.pathParameters['id']!;
            // Traslado ya conocido desde la lista: permite abrir el detalle sin cobertura
            final Object? extra = state.extra;
            return TrasladoDetallePage(
              idTraslado: idTraslado,
              trasladoInicial: extra is TrasladoEntity && extra.id == idTraslado ? extra : null,
            );
          },
          routes: <RouteBase>[
            // Material usado en el servicio (llega el traslado como extra)
            animatedRoute(
              parentNavigatorKey: rootKey,
              path: 'material',
              name: 'traslado-material',
              builder: (GoRouterState state) {
                final Object? extra = state.extra;
                final String? vehiculo = extra is TrasladoEntity ? extra.idVehiculo : null;
                if (extra is! TrasladoEntity || vehiculo == null) {
                  return const TrasladoSinVehiculoPage();
                }
                return ConsumoMaterialPage(trasladoId: extra.id, vehiculoId: vehiculo, codigo: extra.codigo);
              },
            ),
            // Encuesta de satisfacción del paciente (traslado finalizado)
            animatedRoute(
              parentNavigatorKey: rootKey,
              path: 'encuesta',
              name: 'traslado-encuesta',
              builder: (GoRouterState state) {
                final Object? extra = state.extra;
                return EncuestaSatisfaccionPage(
                  trasladoId: state.pathParameters['id']!,
                  codigo: extra is TrasladoEntity ? extra.codigo : null,
                );
              },
            ),
          ],
        ),
      ],
    );
