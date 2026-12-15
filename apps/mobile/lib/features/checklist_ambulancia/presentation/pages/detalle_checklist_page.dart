import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/states/states.dart';
import '../../domain/services/checklist_detalle.dart';
import '../bloc/checklist_bloc.dart';
import '../bloc/checklist_event.dart';
import '../bloc/checklist_state.dart';
import '../cubit/checklist_contexto_cubit.dart';
import '../widgets/detalle/checklist_incidencia_tile.dart';
import '../widgets/detalle/checklist_items_por_categoria.dart';
import '../widgets/detalle/checklist_resumen_card.dart';
import '../widgets/detalle/detalle_checklist_cabecera.dart';

/// Detalle de un checklist guardado (solo lectura)
///
/// Resumen con gráfico, incidencias primero y el resto por categoría.
class DetalleChecklistPage extends StatelessWidget {
  const DetalleChecklistPage({super.key, required this.checklistId});

  final String checklistId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<ChecklistBloc>(
          create: (_) => ChecklistBloc(repository: getIt())..add(ChecklistEvent.verDetalle(checklistId: checklistId)),
        ),
        BlocProvider<ChecklistContextoCubit>(create: (_) => ChecklistContextoCubit(getIt())),
      ],
      child: BlocListener<ChecklistBloc, ChecklistState>(
        listenWhen: (ChecklistState a, ChecklistState b) => b.maybeWhen(viendoDetalle: (_) => true, orElse: () => false),
        listener: (BuildContext context, ChecklistState state) => state.whenOrNull(
          viendoDetalle: (ChecklistVehiculoEntity c) =>
              context.read<ChecklistContextoCubit>().cargarMatricula(c.vehiculoId),
        ),
        child: _DetalleView(checklistId: checklistId),
      ),
    );
  }
}

class _DetalleView extends StatelessWidget {
  const _DetalleView({required this.checklistId});

  final String checklistId;

  @override
  Widget build(BuildContext context) {
    final ChecklistState state = context.watch<ChecklistBloc>().state;
    final ChecklistVehiculoEntity? checklist =
        state.maybeWhen(viendoDetalle: (ChecklistVehiculoEntity c) => c, orElse: () => null);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          DetalleChecklistCabecera(checklist: checklist),
          Expanded(
            child: SafeArea(
              top: false,
              child: state.maybeWhen(
                viendoDetalle: (ChecklistVehiculoEntity c) => _DetalleContenido(checklist: c),
                error: (String mensaje, _) => AppErrorState(
                  title: 'Error',
                  message: mensaje,
                  onRetry: () =>
                      context.read<ChecklistBloc>().add(ChecklistEvent.verDetalle(checklistId: checklistId)),
                ),
                orElse: () => const AppListSkeleton(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetalleContenido extends StatelessWidget {
  const _DetalleContenido({required this.checklist});

  final ChecklistVehiculoEntity checklist;

  @override
  Widget build(BuildContext context) {
    final String? matricula = context.select((ChecklistContextoCubit c) => c.state.matricula);
    final List<ItemChecklistEntity> incidencias = ChecklistDetalle.incidencias(checklist.items);
    final Map<CategoriaChecklist, List<ItemChecklistEntity>> resto = ChecklistDetalle.restoPorCategoria(checklist.items);
    final String observaciones = checklist.observacionesGenerales?.trim() ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: <Widget>[
        ChecklistResumenCard(checklist: checklist, matricula: matricula),
        if (incidencias.isNotEmpty) ...<Widget>[
          const SizedBox(height: 24),
          ChecklistSeccionTitulo(texto: 'Con incidencias (${incidencias.length})'),
          const SizedBox(height: 12),
          for (int i = 0; i < incidencias.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            ChecklistIncidenciaTile(item: incidencias[i]),
          ],
        ],
        for (final MapEntry<CategoriaChecklist, List<ItemChecklistEntity>> e in resto.entries) ...<Widget>[
          const SizedBox(height: 24),
          ChecklistCategoriaOkSection(categoria: e.key, items: e.value),
        ],
        if (observaciones.isNotEmpty) ...<Widget>[
          const SizedBox(height: 24),
          ChecklistObservacionesCard(observaciones: observaciones),
        ],
      ],
    );
  }
}
