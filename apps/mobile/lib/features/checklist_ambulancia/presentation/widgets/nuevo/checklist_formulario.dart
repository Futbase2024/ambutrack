import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../bloc/checklist_bloc.dart';
import '../../bloc/checklist_event.dart';
import 'checklist_elemento.dart';
import 'checklist_pie.dart';
import 'checklist_seccion.dart';

/// Cuerpo del nuevo checklist: secciones plegables por categoría y
/// observaciones generales. La primera sección empieza abierta.
class ChecklistFormulario extends StatelessWidget {
  const ChecklistFormulario({
    super.key,
    required this.tipo,
    required this.items,
    required this.resultados,
    required this.observaciones,
    required this.observacionesController,
  });

  final TipoChecklist tipo;
  final List<ItemChecklistEntity> items;
  final Map<int, ResultadoItem> resultados;
  final Map<int, String> observaciones;
  final TextEditingController observacionesController;

  /// Índices de items agrupados por categoría (orden de aparición)
  Map<CategoriaChecklist, List<int>> get _indicesPorCategoria {
    final Map<CategoriaChecklist, List<int>> agrupados = <CategoriaChecklist, List<int>>{};
    for (int i = 0; i < items.length; i++) {
      agrupados.putIfAbsent(items[i].categoria, () => <int>[]).add(i);
    }
    return agrupados;
  }

  @override
  Widget build(BuildContext context) {
    final ChecklistBloc bloc = context.read<ChecklistBloc>();
    final List<MapEntry<CategoriaChecklist, List<int>>> secciones = _indicesPorCategoria.entries.toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: <Widget>[
        for (int s = 0; s < secciones.length; s++) ...<Widget>[
          ChecklistSeccion(
            // Al cambiar de tipo se recrean las secciones con su estado inicial
            key: ValueKey<String>('${tipo.name}-${secciones[s].key.name}'),
            titulo: secciones[s].key.nombre,
            incidencias: secciones[s].value.where((int i) => resultados[i]?.esIncidencia ?? false).length,
            inicialmenteAbierta: s == 0,
            children: <Widget>[
              for (final int i in secciones[s].value)
                ChecklistElemento(
                  key: ValueKey<String>('${tipo.name}-$i'),
                  item: items[i],
                  resultado: resultados[i],
                  observacion: observaciones[i],
                  onCambio: (ResultadoItem r, String? obs) =>
                      bloc.add(ChecklistEvent.actualizarItem(index: i, resultado: r, observaciones: obs)),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        ChecklistObservacionesGenerales(controller: observacionesController),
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
