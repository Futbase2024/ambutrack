import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/cupos_ausencia_repository.dart';
import 'package:ambutrack_web/features/cuadrante/excepciones_festivos/domain/repositories/excepcion_festivo_repository.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/cubit/calendario_laboral_cubit.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_laboral_view.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/personal_repository.dart';
import 'package:ambutrack_web/features/personal/horarios/domain/repositories/registro_horario_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/turnos_repository.dart';
import 'package:ambutrack_web/features/turnos/presentation/bloc/turnos_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Calendario laboral por trabajador (`/personal/calendario-laboral?persona=<id>`)
class CalendarioLaboralPage extends StatelessWidget {
  const CalendarioLaboralPage({this.personaId, super.key});

  /// Trabajador a abrir directamente (desde su ficha)
  final String? personaId;

  /// Ruta con el trabajador ya seleccionado
  static String rutaDe(String personaId) => '/personal/calendario-laboral?persona=$personaId';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<CalendarioLaboralCubit>(
            create: (BuildContext _) => CalendarioLaboralCubit(
              personal: getIt<PersonalRepository>(),
              turnos: getIt<TurnosRepository>(),
              fichajes: getIt<RegistroHorarioRepository>(),
              festivos: getIt<ExcepcionFestivoRepository>(),
              cupos: getIt<CuposAusenciaRepository>(),
            )..iniciar(personaId: personaId),
          ),
          // Crear, editar y borrar turnos desde el calendario
          BlocProvider<TurnosBloc>(create: (BuildContext _) => getIt<TurnosBloc>()),
        ],
        child: const Scaffold(backgroundColor: AppColors.surfacePage, body: CalendarioLaboralView()),
      ),
    );
  }
}
