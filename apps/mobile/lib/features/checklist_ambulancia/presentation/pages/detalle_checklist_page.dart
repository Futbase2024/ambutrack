import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/widgets/states/states.dart';
import '../bloc/checklist_bloc.dart';
import '../bloc/checklist_event.dart';
import '../bloc/checklist_state.dart';
import '../widgets/checklist_stats_card.dart';
import '../widgets/detalle/checklist_cabecera_card.dart';
import '../widgets/detalle/checklist_items_por_categoria.dart';

/// Página de detalle de checklist (solo lectura)
///
/// Muestra todos los datos de un checklist ya guardado
class DetalleChecklistPage extends StatelessWidget {
  const DetalleChecklistPage({
    super.key,
    required this.checklistId,
  });

  final String checklistId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ChecklistBloc(repository: getIt())
        ..add(ChecklistEvent.verDetalle(checklistId: checklistId)),
      child: Scaffold(
        backgroundColor: AppColors.gray50,
        appBar: AppBar(
          title: const Text('Detalle de Checklist'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: BlocBuilder<ChecklistBloc, ChecklistState>(
            builder: (context, state) {
              return state.maybeWhen(
                loading: () => const AppListSkeleton(),
                viendoDetalle: (checklist) => _DetalleContent(checklist: checklist),
                error: (mensaje, vehiculoId) => AppErrorState(
                  title: 'Error',
                  message: mensaje,
                  onRetry: () => context.read<ChecklistBloc>().add(ChecklistEvent.verDetalle(checklistId: checklistId)),
                ),
                // Resto de estados no aplican a la vista de detalle
                orElse: () => const SizedBox.shrink(),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Contenido del detalle
class _DetalleContent extends StatelessWidget {
  const _DetalleContent({required this.checklist});

  final ChecklistVehiculoEntity checklist;

  @override
  Widget build(BuildContext context) {
    final String? observaciones = checklist.observacionesGenerales;

    return ListView(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      children: [
        ChecklistCabeceraCard(checklist: checklist),
        const SizedBox(height: AppSizes.spacingMedium),
        ChecklistStatsCard(checklist: checklist),
        const SizedBox(height: AppSizes.spacingMedium),
        ChecklistItemsPorCategoria(items: checklist.items),
        const SizedBox(height: AppSizes.spacingMedium),
        if (observaciones != null && observaciones.isNotEmpty) ChecklistObservacionesCard(observaciones: observaciones),
      ],
    );
  }
}
