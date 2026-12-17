import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../widgets/dialogs/dialogo_base_stitch.dart';
import '../info_actualizacion.dart';

/// Avisa de que hay una versión nueva. Devuelve `true` si el usuario pulsa "Actualizar".
///
/// Si la actualización es obligatoria no hay botón "Más tarde" ni se puede cerrar con atrás.
Future<bool> mostrarDialogoActualizacionDisponible(BuildContext context, InfoActualizacion info) async {
  final bool? aceptar = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (dialogContext) => DialogoActualizacionDisponible(info: info),
  );
  return aceptar ?? false;
}

class DialogoActualizacionDisponible extends StatelessWidget {
  const DialogoActualizacionDisponible({required this.info, super.key});

  final InfoActualizacion info;

  @override
  Widget build(BuildContext context) {
    final String novedades = info.changelog.trim();
    final StringBuffer mensaje = StringBuffer('Versión ${info.version}');
    if (novedades.isNotEmpty) {
      mensaje.write('\n\n$novedades');
    }
    if (info.obligatoria) {
      mensaje.write('\n\nEsta actualización es necesaria para seguir usando EmerTrack.');
    }

    return PopScope(
      canPop: !info.obligatoria,
      child: DialogoBaseStitch(
        icon: Icons.system_update_rounded,
        iconColor: AppColors.primary,
        title: 'Nueva versión disponible',
        message: mensaje.toString(),
        messageMaxLines: 12,
        actions: <Widget>[
          if (!info.obligatoria)
            BotonDialogoSecundario(
              label: 'Más tarde',
              onPressed: () => Navigator.of(context).pop(false),
            ),
          BotonDialogoPrincipal(
            label: 'Actualizar',
            color: AppColors.primary,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
  }
}
