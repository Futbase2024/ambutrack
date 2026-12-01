import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../features/checklist_ambulancia/presentation/bloc/checklist_bloc.dart';
import '../../../features/checklist_ambulancia/presentation/pages/checklist_ambulancia_page.dart';
import '../../../features/checklist_ambulancia/presentation/pages/detalle_checklist_page.dart';
import '../../../features/checklist_ambulancia/presentation/pages/nuevo_checklist_page.dart';
import '../../di/injection.dart';
import 'route_transitions.dart';

/// Checklist de Ambulancia con sus subrutas (nuevo y detalle)
GoRoute checklistAmbulanciaRoute() => animatedRoute(
      path: '/checklist-ambulancia',
      name: 'checklist-ambulancia',
      builder: (_) => const ChecklistAmbulanciaPage(),
      routes: <RouteBase>[
        // Nuevo checklist
        animatedRoute(
          path: 'nuevo',
          name: 'nuevo-checklist',
          builder: (GoRouterState state) {
            final vehiculoId = state.uri.queryParameters['vehiculoId']!;
            return BlocProvider(
              create: (context) => ChecklistBloc(repository: getIt()),
              child: NuevoChecklistPage(vehiculoId: vehiculoId),
            );
          },
        ),
        // Detalle de checklist
        animatedRoute(
          path: ':id',
          name: 'detalle-checklist',
          builder: (GoRouterState state) {
            final checklistId = state.pathParameters['id']!;
            return BlocProvider(
              create: (context) => ChecklistBloc(repository: getIt()),
              child: DetalleChecklistPage(checklistId: checklistId),
            );
          },
        ),
      ],
    );
