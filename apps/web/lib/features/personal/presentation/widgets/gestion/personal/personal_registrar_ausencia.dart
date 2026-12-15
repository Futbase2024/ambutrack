import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/ausencias_bloc.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/ausencias_event.dart';
import 'package:ambutrack_web/features/ausencias/presentation/widgets/ausencia_form_dialog.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Abre el formulario de ausencia (baja, vacaciones, permiso…) con [persona] ya elegida.
///
/// Se resuelve al cerrar el formulario; quien llama recarga entonces la situación.
Future<void> registrarAusenciaPara(BuildContext context, PersonalEntity persona) {
  debugPrint('📅 Registrar ausencia desde la ficha de ${persona.nombreCompleto}');
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<AusenciasBloc>(
      create: (BuildContext _) => getIt<AusenciasBloc>()..add(const AusenciasLoadRequested()),
      child: AusenciaFormDialog(personalInicialId: persona.id),
    ),
  );
}
