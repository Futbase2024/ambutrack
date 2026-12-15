import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/states/states.dart';
import '../../domain/services/checklist_resumen.dart';
import '../bloc/checklist_bloc.dart';
import '../bloc/checklist_event.dart';
import '../bloc/checklist_state.dart';
import '../cubit/checklist_contexto_cubit.dart';
import 'cargando_mensaje_view.dart';
import 'lista/checklist_historial_tile.dart';
import 'lista/checklist_hoy_card.dart';

/// Cuerpo de la lista de checklists según el estado del BLoC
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
        return state.maybeWhen(
          historialCargado: (checklists, vehiculoId) => _Lista(
            checklists: checklists,
            onCrearChecklist: onCrearChecklist,
            onAbrirDetalle: onAbrirDetalle,
          ),
          guardando: () => const CargandoMensajeView(mensaje: 'Guardando checklist...'),
          error: (mensaje, vehiculoId) => AppErrorState(
            title: 'Error',
            message: mensaje,
            onRetry: vehiculoId == null
                ? null
                : () => context.read<ChecklistBloc>().add(ChecklistEvent.cargarHistorial(vehiculoId: vehiculoId)),
          ),
          // initial/loading y los estados de las páginas de nuevo/detalle
          orElse: () => const AppListSkeleton(),
        );
      },
    );
  }
}

/// Tarjeta de hoy + sección "Historial", con pull-to-refresh
class _Lista extends StatelessWidget {
  const _Lista({required this.checklists, required this.onCrearChecklist, required this.onAbrirDetalle});

  final List<ChecklistVehiculoEntity> checklists;
  final VoidCallback onCrearChecklist;
  final void Function(String checklistId) onAbrirDetalle;

  @override
  Widget build(BuildContext context) {
    final int? elementos = context.select((ChecklistContextoCubit c) => c.state.elementosDiario);
    return RefreshIndicator(
      onRefresh: () async {
        context.read<ChecklistBloc>().add(const ChecklistEvent.refrescarHistorial());
        await Future<void>.delayed(const Duration(milliseconds: 500));
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: <Widget>[
          ChecklistHoyCard(
            hecho: ChecklistResumen.deHoy(checklists, DateTime.now()),
            elementos: elementos,
            onEmpezar: onCrearChecklist,
            onVer: onAbrirDetalle,
          ),
          const SizedBox(height: 24),
          Text('Historial', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
          const SizedBox(height: 12),
          if (checklists.isEmpty)
            Text(
              'Aún no hay checklists de este vehículo.',
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
            ),
          for (final ChecklistVehiculoEntity c in checklists)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ChecklistHistorialTile(checklist: c, onTap: () => onAbrirDetalle(c.id)),
            ),
        ],
      ),
    );
  }
}
