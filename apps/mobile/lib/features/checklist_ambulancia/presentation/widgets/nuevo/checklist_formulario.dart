import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../bloc/checklist_bloc.dart';
import '../../bloc/checklist_event.dart';
import '../categoria_section.dart';
import '../item_checklist_tile.dart';
import 'checklist_progreso_header.dart';
import 'datos_adicionales_section.dart';

/// Formulario de un nuevo checklist: progreso, items por categoría y datos adicionales
class ChecklistFormulario extends StatelessWidget {
  const ChecklistFormulario({
    super.key,
    required this.items,
    required this.resultados,
    required this.observaciones,
    required this.tipoSeleccionado,
    required this.onTipoChanged,
    required this.kilometrajeController,
    required this.observacionesController,
  });

  final List<ItemChecklistEntity> items;
  final Map<int, ResultadoItem> resultados;
  final Map<int, String> observaciones;
  final TipoChecklist tipoSeleccionado;
  final ValueChanged<TipoChecklist> onTipoChanged;
  final TextEditingController kilometrajeController;
  final TextEditingController observacionesController;

  /// Índices de items agrupados por categoría (orden de aparición)
  Map<CategoriaChecklist, List<int>> get _indicesPorCategoria {
    final Map<CategoriaChecklist, List<int>> agrupados = <CategoriaChecklist, List<int>>{};
    for (var i = 0; i < items.length; i++) {
      agrupados.putIfAbsent(items[i].categoria, () => <int>[]).add(i);
    }
    return agrupados;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Barra de progreso fija
        ChecklistProgresoHeader(
          tipoSeleccionado: tipoSeleccionado,
          onTipoChanged: onTipoChanged,
          itemsCompletados: resultados.length,
          totalItems: items.length,
        ),
        // Lista de items scrollable
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            children: [
              for (final MapEntry<CategoriaChecklist, List<int>> entry in _indicesPorCategoria.entries) ...[
                CategoriaSection(
                  categoria: entry.key,
                  initiallyExpanded: true,
                  children: [
                    for (final int index in entry.value)
                      ItemChecklistTile(
                        item: items[index],
                        index: index,
                        resultado: resultados[index],
                        observaciones: observaciones[index],
                        onResultadoChanged: (resultado) => context
                            .read<ChecklistBloc>()
                            .add(ChecklistEvent.actualizarItem(index: index, resultado: resultado)),
                        onObservacionesChanged: (obs) => context.read<ChecklistBloc>().add(
                              ChecklistEvent.actualizarItem(
                                index: index,
                                resultado: resultados[index]!,
                                observaciones: obs,
                              ),
                            ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSizes.spacingMedium),
              ],
              const SizedBox(height: AppSizes.spacingSmall),
              DatosAdicionalesSection(
                kilometrajeController: kilometrajeController,
                observacionesController: observacionesController,
              ),
              const SizedBox(height: 80), // Espacio para el botón flotante
            ],
          ),
        ),
      ],
    );
  }
}

/// Vista de confirmación mostrada justo tras guardar (antes de cerrar la página)
class ChecklistGuardadoView extends StatelessWidget {
  const ChecklistGuardadoView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, size: 64, color: AppColors.success),
          SizedBox(height: AppSizes.spacingMedium),
          Text('Checklist guardado exitosamente', style: AppTextStyles.subtitle),
        ],
      ),
    );
  }
}
