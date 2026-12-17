import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../routes/jefe_mantenimiento_routes.dart';

/// Botón de cabecera "Planificar" que abre "Planificar mantenimiento".
///
/// Con [compactoConSelector], si la cabecera también lleva el selector de modo (usuario con
/// varios modos) se muestra solo el icono para que quepa el título.
class JmBotonPlanificar extends StatelessWidget {
  const JmBotonPlanificar({super.key, this.compactoConSelector = false});

  final bool compactoConSelector;

  @override
  Widget build(BuildContext context) {
    void abrir() => context.push<void>(rutaPlanificarMantenimiento);
    final bool compacto = compactoConSelector && modosDisponiblesDe(context.watch<AuthBloc>().state).length > 1;
    if (!compacto) {
      return JefaturaBotonCabecera(icono: Icons.calendar_month_outlined, texto: 'Planificar', onPressed: abrir);
    }
    return IconButton.outlined(
      tooltip: 'Planificar mantenimiento',
      onPressed: abrir,
      icon: const Icon(Icons.calendar_month_outlined, size: 20, color: AppColors.primary),
      style: IconButton.styleFrom(
        side: const BorderSide(color: AppColors.outline),
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
