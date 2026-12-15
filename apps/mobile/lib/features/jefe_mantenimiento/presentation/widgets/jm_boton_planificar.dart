import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../routes/jefe_mantenimiento_routes.dart';

/// Botón de cabecera que abre "Planificar mantenimiento"
class JmBotonPlanificar extends StatelessWidget {
  const JmBotonPlanificar({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Planificar mantenimiento',
      onPressed: () => context.push<void>(rutaPlanificarMantenimiento),
      icon: const Icon(Icons.calendar_month_outlined),
      color: AppColors.primary,
    );
  }
}
