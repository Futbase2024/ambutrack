import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_grid_columns_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// Pide el nombre de una vista nueva. Si ya existe, se reemplaza.
Future<String?> showGestionSaveViewDialog({required BuildContext context, required List<String> existing}) {
  final TextEditingController controller = TextEditingController();
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) {
      void guardar() {
        final String name = controller.text.trim();
        if (name.isNotEmpty) {
          Navigator.of(dialogContext).pop(name);
        }
      }

      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SafeArea(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const GestionDialogTitle(
                    icon: Icons.bookmark_add_outlined,
                    title: 'Guardar vista',
                    subtitle: 'Guarda columnas, filtros y orden actuales con un nombre.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => guardar(),
                    decoration: InputDecoration(
                      labelText: 'Nombre de la vista',
                      hintText: 'Ej.: Diálisis de mañana',
                      helperText: existing.isEmpty ? null : 'Si usas un nombre existente, se reemplaza',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancelar')),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: guardar,
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Guardar'),
                        style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  ).whenComplete(controller.dispose);
}

/// Elige una vista para eliminarla (con confirmación)
Future<String?> showGestionDeleteViewDialog({required BuildContext context, required List<String> names}) async {
  final String? name = await showDialog<String>(
    context: context,
    builder: (BuildContext dialogContext) => SimpleDialog(
      title: const Text('Eliminar una vista'),
      children: <Widget>[
        for (final String n in names)
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(n),
            child: Row(
              children: <Widget>[
                const Icon(Icons.bookmark_outline, size: 18, color: AppColors.gray600),
                const SizedBox(width: 10),
                Text(n),
              ],
            ),
          ),
      ],
    ),
  );
  if (name == null || !context.mounted) {
    return null;
  }
  final bool? ok = await showSimpleConfirmationDialog(
    context: context,
    title: 'Eliminar vista',
    message: '¿Eliminar la vista «$name»?',
    confirmText: 'Eliminar',
    icon: Icons.delete_outline,
  );
  return ok == true ? name : null;
}
