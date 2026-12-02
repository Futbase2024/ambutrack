import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_sizes.dart';
import '../../../../core/widgets/states/states.dart';
import '../bloc/checklist_bloc.dart';
import '../bloc/checklist_event.dart';
import '../bloc/checklist_state.dart';
import 'cargando_mensaje_view.dart';
import 'checklist_card.dart';
import 'empty_checklist_view.dart';

/// Cuerpo de la página de checklist: historial según el estado del BLoC
class ChecklistHistorialBody extends StatelessWidget {
  const ChecklistHistorialBody({
    super.key,
    required this.onCrearChecklist,
    required this.onAbrirDetalle,
  });

  final VoidCallback onCrearChecklist;
  final void Function(String checklistId) onAbrirDetalle;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChecklistBloc, ChecklistState>(
      builder: (context, state) {
        return state.when(
          initial: () => const AppListSkeleton(),
          loading: () => const AppListSkeleton(),
          historialCargado: (checklists, vehiculoId) => checklists.isEmpty
              ? EmptyChecklistView(onCrearChecklist: onCrearChecklist)
              : _HistorialLista(checklists: checklists, onAbrirDetalle: onAbrirDetalle),
          // Estos estados se gestionan en las páginas de nuevo checklist / detalle
          creandoChecklist: (vehiculoId, tipo, items, resultados, obs) => const SizedBox.shrink(),
          guardando: () => const CargandoMensajeView(mensaje: 'Guardando checklist...'),
          checklistGuardado: (checklist) => const SizedBox.shrink(),
          viendoDetalle: (checklist) => const SizedBox.shrink(),
          error: (mensaje, vehiculoId) => AppErrorState(
            title: 'Error',
            message: mensaje,
            onRetry: vehiculoId == null
                ? null
                : () => context.read<ChecklistBloc>().add(ChecklistEvent.cargarHistorial(vehiculoId: vehiculoId)),
          ),
        );
      },
    );
  }
}

/// Lista de checklists con pull-to-refresh
class _HistorialLista extends StatelessWidget {
  const _HistorialLista({required this.checklists, required this.onAbrirDetalle});

  final List<ChecklistVehiculoEntity> checklists;
  final void Function(String checklistId) onAbrirDetalle;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<ChecklistBloc>().add(const ChecklistEvent.refrescarHistorial());
        // Esperar un poco para que se complete
        await Future<void>.delayed(const Duration(milliseconds: 500));
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        itemCount: checklists.length,
        itemBuilder: (context, index) {
          final ChecklistVehiculoEntity checklist = checklists[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ChecklistCard(
              checklist: checklist,
              onTap: () => onAbrirDetalle(checklist.id),
            ),
          );
        },
      ),
    );
  }
}
