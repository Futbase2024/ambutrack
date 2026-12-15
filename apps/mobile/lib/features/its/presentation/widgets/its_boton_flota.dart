import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';

/// Botón de la cabecera de Flota que abre la lista de ITS del modo
class ItsBotonFlota extends StatelessWidget {
  const ItsBotonFlota({super.key, required this.rutaIts});

  final String rutaIts;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => context.push<void>(rutaIts),
      tooltip: 'ITS de la flota',
      icon: const Icon(Icons.verified_outlined, color: AppColors.primary),
    );
  }
}
