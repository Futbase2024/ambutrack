import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/states/states.dart';
import '../../bloc/checklist/checklist_bloc.dart';
import '../../bloc/checklist/checklist_event.dart';
import '../../bloc/checklist/checklist_state.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_bloc.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_event.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_state.dart';
import '../common/vehiculo_info_header.dart';
import 'checklist_categoria_section.dart';
import 'checklist_inputs.dart';

/// Contenido del checklist mensual según el estado del vehículo y la plantilla.
class ChecklistMensualContenido extends StatelessWidget {
  const ChecklistMensualContenido({
    super.key,
    required this.checklistState,
    required this.kilometrajeController,
    required this.observacionesController,
  });

  final ChecklistState checklistState;
  final TextEditingController kilometrajeController;
  final TextEditingController observacionesController;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VehiculoAsignadoBloc, VehiculoAsignadoState>(
      builder: (context, vehiculoState) {
        if (checklistState is ChecklistLoading || vehiculoState is VehiculoAsignadoLoading) {
          return const AppListSkeleton();
        }
        if (vehiculoState is! VehiculoAsignadoLoaded) {
          return AppErrorState(
            message: vehiculoState is VehiculoAsignadoError
                ? vehiculoState.message
                : 'No se pudo cargar información del vehículo',
            onRetry: () => context.read<VehiculoAsignadoBloc>().add(const RefreshVehiculoAsignado()),
          );
        }
        final VehiculoEntity vehiculo = vehiculoState.vehiculo;
        final ChecklistState estado = checklistState;
        if (estado is ChecklistInitial) {
          _cargarPlantilla(context, vehiculo.id);
          return const AppListSkeleton();
        }
        if (estado is ChecklistError) {
          return AppErrorState(
            message: estado.message,
            onRetry: () => _cargarPlantilla(context, vehiculo.id),
          );
        }
        if (estado is! ChecklistTemplateLoaded) return const SizedBox.shrink();
        return _ChecklistFormulario(
          vehiculo: vehiculo,
          items: estado.items,
          kilometrajeController: kilometrajeController,
          observacionesController: observacionesController,
        );
      },
    );
  }

  /// Carga la plantilla mensual tras el frame actual (aún no cargada).
  void _cargarPlantilla(BuildContext context, String vehiculoId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        context.read<ChecklistBloc>().add(LoadChecklistTemplate(TipoChecklist.mensual, vehiculoId));
      }
    });
  }
}

/// Formulario con cabecera, kilometraje, categorías y observaciones.
class _ChecklistFormulario extends StatelessWidget {
  const _ChecklistFormulario({
    required this.vehiculo,
    required this.items,
    required this.kilometrajeController,
    required this.observacionesController,
  });

  final VehiculoEntity vehiculo;
  final List<ItemChecklistEntity> items;
  final TextEditingController kilometrajeController;
  final TextEditingController observacionesController;

  @override
  Widget build(BuildContext context) {
    // Agrupar items por categoría
    final Map<CategoriaChecklist, List<ItemChecklistEntity>> porCategoria =
        <CategoriaChecklist, List<ItemChecklistEntity>>{};
    for (final ItemChecklistEntity item in items) {
      porCategoria.putIfAbsent(item.categoria, () => <ItemChecklistEntity>[]).add(item);
    }

    return Column(
      children: [
        VehiculoInfoHeader(vehiculo: vehiculo, footer: const _ProtocoloInfo()),
        KilometrajeInput(controller: kilometrajeController),
        Expanded(
          child: porCategoria.isEmpty
              ? const AppEmptyState(icon: Icons.checklist, title: 'No hay items en la plantilla')
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSizes.paddingMedium),
                  itemCount: porCategoria.length + 1,
                  itemBuilder: (context, index) {
                    if (index == porCategoria.length) {
                      return ObservacionesInput(controller: observacionesController);
                    }
                    final CategoriaChecklist categoria = porCategoria.keys.elementAt(index);
                    return ChecklistCategoriaSection(categoria: categoria, items: porCategoria[categoria]!);
                  },
                ),
        ),
      ],
    );
  }
}

/// Fila informativa del protocolo A2.
class _ProtocoloInfo extends StatelessWidget {
  const _ProtocoloInfo();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.calendar_month, size: 20, color: AppColors.gray600),
        const SizedBox(width: AppSizes.spacingSmall),
        Text(
          'Protocolo A2 - Día 1 del mes',
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray700, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
