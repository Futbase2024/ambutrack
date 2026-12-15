import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// Campo de formulario con la etiqueta encima (patrón `input-field` de Stitch).
///
/// El [child] suele ser un `TextFormField` sin `labelText`; el estilo del
/// borde, el radio y la altura vienen del `inputDecorationTheme` global.
class AppLabeledField extends StatelessWidget {
  const AppLabeledField({
    required this.label,
    required this.child,
    super.key,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            height: 18 / 13,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
