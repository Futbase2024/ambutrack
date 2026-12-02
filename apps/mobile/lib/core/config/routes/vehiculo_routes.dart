import 'package:go_router/go_router.dart';

import '../../../features/caducidades/presentation/pages/caducidades_page.dart';
import '../../../features/equipamiento/presentation/pages/equipamiento_page.dart';
import '../../../features/vehiculo/presentation/pages/checklist/checklist_mensual_page.dart';
import '../../../features/vehiculo/presentation/pages/historial/historial_page.dart';
import '../../../features/vehiculo/presentation/pages/incidencias/reportar_incidencia_page.dart';
import '../../../features/vehiculo/presentation/pages/vehiculo_page.dart';
import 'route_transitions.dart';

/// Vehículo con incidencias, checklist mensual, equipamiento, caducidades e historial
GoRoute vehiculoRoute() => animatedRoute(
      path: '/vehiculo',
      name: 'vehiculo',
      builder: (_) => const VehiculoPage(),
      routes: <RouteBase>[
        // Reportar incidencia
        animatedRoute(
          path: 'reportar-incidencia',
          name: 'reportar-incidencia',
          builder: (_) => const ReportarIncidenciaPage(),
        ),
        // Checklist mensual
        animatedRoute(
          path: 'checklist',
          name: 'checklist-mensual',
          builder: (_) => const ChecklistMensualPage(),
        ),
        // Equipamiento (dotación por plantilla)
        animatedRoute(
          path: 'equipamiento',
          name: 'equipamiento',
          builder: (_) => const EquipamientoPage(),
        ),
        // Caducidades
        animatedRoute(
          path: 'caducidades',
          name: 'caducidades',
          builder: (_) => const CaducidadesPage(),
        ),
        // Historial
        animatedRoute(
          path: 'historial',
          name: 'historial',
          builder: (_) => const HistorialPage(),
        ),
      ],
    );
