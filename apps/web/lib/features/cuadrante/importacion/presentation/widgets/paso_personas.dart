import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_searchable_dropdown.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/emparejador_personal.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_cubit.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/importacion_cuadrante_state.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/widgets/importacion_formato.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Paso 2: emparejar cada nombre de la hoja con su ficha de personal
class PasoPersonas extends StatelessWidget {
  const PasoPersonas({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportacionCuadranteCubit, ImportacionCuadranteState>(
      buildWhen: (ImportacionCuadranteState a, ImportacionCuadranteState b) =>
          a.seleccion != b.seleccion || a.hoja != b.hoja,
      builder: (BuildContext context, ImportacionCuadranteState state) {
        final List<FilaCuadrante> filas = state.hoja?.filas ?? const <FilaCuadrante>[];
        final List<AppSearchableDropdownItem<String>> opciones = <AppSearchableDropdownItem<String>>[
          for (final PersonaImportableEntity p in state.datos?.personal ?? const <PersonaImportableEntity>[])
            if (p.activo) AppSearchableDropdownItem<String>(value: p.id, label: p.nombreCompleto.toUpperCase()),
        ];
        final Set<String> repetidas = state.personasRepetidas;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.paddingXl, AppSizes.padding, AppSizes.paddingXl, 0),
              child: Text(
                '${state.seleccion.length} de ${filas.length} personas emparejadas. '
                'Las filas sin persona se ignoran. Los emparejamientos hechos a mano se recordarán el mes siguiente.',
                style: const TextStyle(color: AppColors.gray700),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSizes.paddingXl),
                itemCount: filas.length,
                separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.outline),
                itemBuilder: (BuildContext context, int i) => _FilaPersona(
                  fila: filas[i],
                  sugerencia: state.sugerencias[filas[i].filaExcel],
                  elegida: state.seleccion[filas[i].filaExcel],
                  repetida: repetidas.contains(state.seleccion[filas[i].filaExcel]),
                  opciones: opciones,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FilaPersona extends StatelessWidget {
  const _FilaPersona({
    required this.fila,
    required this.sugerencia,
    required this.elegida,
    required this.repetida,
    required this.opciones,
  });

  final FilaCuadrante fila;
  final ResultadoEmparejamiento? sugerencia;
  final String? elegida;
  final bool repetida;
  final List<AppSearchableDropdownItem<String>> opciones;

  @override
  Widget build(BuildContext context) {
    final MetodoEmparejamiento metodo = sugerencia?.metodo ?? MetodoEmparejamiento.ninguno;
    final bool cambiada = elegida != sugerencia?.personalId;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.spacingSmall),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 48,
            child: Text(
              'Fila ${fila.filaExcel}',
              style: const TextStyle(fontSize: AppSizes.fontXs, color: AppColors.gray500),
            ),
          ),
          SizedBox(
            width: 300,
            child: Text(
              fila.nombre,
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.gray900),
            ),
          ),
          SizedBox(
            width: 130,
            child: _Badge(
              texto: elegida == null ? 'Ignorada' : (cambiada ? 'Elegida a mano' : ImportacionFormato.metodo(metodo)),
              color: elegida == null
                  ? AppColors.gray500
                  : (cambiada ? AppColors.secondary : ImportacionFormato.colorMetodo(metodo)),
            ),
          ),
          Expanded(
            child: AppSearchableDropdown<String>(
              value: elegida,
              items: opciones,
              hint: 'Sin emparejar (se ignorará)',
              searchHint: 'Buscar persona...',
              onChanged: (String? id) => context.read<ImportacionCuadranteCubit>().elegirPersona(fila.filaExcel, id),
            ),
          ),
          if (repetida) ...<Widget>[
            const SizedBox(width: AppSizes.spacingSmall),
            const Tooltip(
              message: 'Esta persona está elegida en otra fila',
              child: Icon(Icons.error_outline, color: AppColors.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          ),
          child: Text(
            texto,
            style: TextStyle(fontSize: AppSizes.fontXs, fontWeight: FontWeight.w600, color: color),
          ),
        ),
      ),
    );
  }
}
