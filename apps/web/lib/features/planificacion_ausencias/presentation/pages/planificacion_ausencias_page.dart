import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/ausencias_bloc.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/ausencias_event.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/widgets/plan_view.dart';
import 'package:ambutrack_web/features/vacaciones/presentation/bloc/vacaciones_bloc.dart';
import 'package:ambutrack_web/features/vacaciones/presentation/bloc/vacaciones_event.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Planificación de vacaciones y ausencias (`/personal/ausencias/planificacion`).
///
/// Reutiliza los BLoCs de Vacaciones y Ausencias: la aprobación y el rechazo
/// pasan por los mismos eventos que las pantallas de gestión.
class PlanificacionAusenciasPage extends StatelessWidget {
  const PlanificacionAusenciasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<VacacionesBloc>(
            create: (BuildContext _) => getIt<VacacionesBloc>()..add(const VacacionesLoadRequested()),
          ),
          BlocProvider<AusenciasBloc>(
            create: (BuildContext _) => getIt<AusenciasBloc>()..add(const AusenciasLoadRequested()),
          ),
        ],
        child: const Scaffold(
          backgroundColor: AppColors.surfacePage,
          body: PlanView(),
        ),
      ),
    );
  }
}
