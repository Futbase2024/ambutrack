import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../bloc/registro_horario_state.dart';

/// `true`/`false` si el estado indica si hay turno abierto; `null` si aún no se sabe
/// (cargando, fichando, error…). Útil como `buildWhen` para no parpadear.
bool? turnoActivoDe(RegistroHorarioState state) {
  return switch (state) {
    RegistroHorarioLoadedWithContext() => state.estadoActual == EstadoFichaje.dentro,
    RegistroHorarioLoaded() => state.estadoActual == EstadoFichaje.dentro,
    _ => null,
  };
}

/// Avisa de que [seccion] solo está disponible con el turno iniciado
Future<void> avisarRequiereTurno(BuildContext context, String seccion) {
  return showProfessionalResultDialog(
    context,
    title: 'Inicia tu turno',
    message: '$seccion está disponible con el turno iniciado. Ficha la entrada desde Inicio para acceder.',
    icon: Icons.schedule_rounded,
    iconColor: AppColors.info,
  );
}
