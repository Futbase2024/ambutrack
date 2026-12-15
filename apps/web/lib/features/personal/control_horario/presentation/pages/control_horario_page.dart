import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/control_horario/data/control_horario_repository_impl.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/bloc/control_horario_bloc.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/control_horario_barras.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/control_horario_view.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/personal_repository.dart';
import 'package:ambutrack_web/features/personal/horarios/domain/repositories/registro_horario_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/turnos_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Control horario completo: jornadas, incidencias, correcciones auditadas e informes
class ControlHorarioPage extends StatelessWidget {
  const ControlHorarioPage({this.tabInicial = ControlHorarioTab.hoy, super.key});

  final ControlHorarioTab tabInicial;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocProvider<ControlHorarioBloc>(
        create: (BuildContext _) => ControlHorarioBloc(
          personalRepository: getIt<PersonalRepository>(),
          turnosRepository: getIt<TurnosRepository>(),
          fichajesRepository: getIt<RegistroHorarioRepository>(),
          controlHorarioRepository: ControlHorarioRepositoryImpl(),
        ),
        child: Scaffold(
          backgroundColor: AppColors.backgroundLight,
          body: ControlHorarioView(tabInicial: tabInicial),
        ),
      ),
    );
  }
}
