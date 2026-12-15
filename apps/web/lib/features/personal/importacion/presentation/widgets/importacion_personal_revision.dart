import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/personal/importacion/domain/preparador_importacion_personal.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/cubit/importacion_personal_cubit.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/cubit/importacion_personal_state.dart';
import 'package:ambutrack_web/features/personal/importacion/presentation/widgets/importacion_personal_fila.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Segundo paso: tabla con cada trabajador leído y casilla para importarlo o no
class ImportacionPersonalRevision extends StatelessWidget {
  const ImportacionPersonalRevision({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportacionPersonalCubit, ImportacionPersonalState>(
      builder: (BuildContext context, ImportacionPersonalState state) {
        final List<FilaRevision> visibles = state.visibles;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Resumen(state: state),
            _Filtros(state: state),
            const Divider(height: 1, color: AppColors.outline),
            _CabeceraTabla(state: state, visibles: visibles),
            const Divider(height: 1, color: AppColors.outline),
            Expanded(
              child: visibles.isEmpty
                  ? const Center(
                      child: Text('Ninguna fila coincide con el filtro', style: TextStyle(color: AppColors.gray500)),
                    )
                  : ListView.separated(
                      itemCount: visibles.length,
                      separatorBuilder: (BuildContext _, int _) => const Divider(height: 1, color: AppColors.gray200),
                      itemBuilder: (BuildContext _, int i) => ImportacionPersonalFila(
                        revision: visibles[i],
                        marcada: state.seleccion.contains(visibles[i].indice),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.state});

  final ImportacionPersonalState state;

  @override
  Widget build(BuildContext context) {
    final String avisos = state.avisosLectura.map((String a) => '\n• $a').join();
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSizes.paddingLarge, AppSizes.padding, AppSizes.paddingLarge, 0),
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: state.avisosLectura.isEmpty ? AppColors.infoSoft : AppColors.warningSoft,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            state.avisosLectura.isEmpty ? Icons.info_outline : Icons.warning_amber_rounded,
            color: state.avisosLectura.isEmpty ? AppColors.info : AppColors.warning,
          ),
          const SizedBox(width: AppSizes.spacingSmall),
          Expanded(
            child: Text(
              '${state.archivoNombre ?? 'Listado'}: ${state.filas.length} trabajadores leídos. '
              'Las nuevas van marcadas; las que ya existen solo rellenan datos vacíos si las marcas. '
              'Pulsa el lápiz para corregir nombre, apellidos u otros datos.$avisos',
              style: const TextStyle(color: AppColors.gray800, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({required this.state});

  final ImportacionPersonalState state;

  @override
  Widget build(BuildContext context) {
    final ImportacionPersonalCubit cubit = context.read<ImportacionPersonalCubit>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingLarge, vertical: AppSizes.paddingMedium),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Wrap(
              spacing: AppSizes.spacingSmall,
              runSpacing: AppSizes.spacingSmall,
              children: <Widget>[
                for (final FiltroImportacionPersonal f in FiltroImportacionPersonal.values)
                  ChoiceChip(
                    label: Text('${f.etiqueta} (${state.contar(f)})'),
                    selected: state.filtro == f,
                    selectedColor: AppColors.primarySoft,
                    onSelected: (_) => cubit.cambiarFiltro(f),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.spacingMedium),
          SizedBox(
            width: 260,
            child: TextField(
              decoration: const InputDecoration(
                isDense: true,
                prefixIcon: Icon(Icons.search, size: AppSizes.iconMedium),
                hintText: 'Buscar nombre, DNI, población...',
                border: OutlineInputBorder(),
              ),
              onChanged: cubit.buscar,
            ),
          ),
        ],
      ),
    );
  }
}

/// Anchos de columna compartidos por la cabecera y las filas
class ColumnasImportacion {
  const ColumnasImportacion._();

  static const double casilla = 48;
  static const double estado = 110;
  static const double dni = 110;
  static const double telefonos = 110;
  static const double editar = 48;
  static const int nombre = 26;
  static const int email = 20;
  static const int poblacion = 16;
  static const int detalle = 30;
}

class _CabeceraTabla extends StatelessWidget {
  const _CabeceraTabla({required this.state, required this.visibles});

  final ImportacionPersonalState state;
  final List<FilaRevision> visibles;

  @override
  Widget build(BuildContext context) {
    final List<FilaRevision> marcables = visibles.where((FilaRevision f) => f.seleccionable).toList();
    final int marcadas = marcables.where((FilaRevision f) => state.seleccion.contains(f.indice)).length;
    final bool? valor = marcadas == 0 ? false : (marcadas == marcables.length ? true : null);
    const TextStyle estilo =
        TextStyle(fontSize: AppSizes.fontSmall, fontWeight: FontWeight.w700, color: AppColors.tableHeaderText);
    return Container(
      color: AppColors.tableHeaderBg,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding),
      height: 40,
      child: Row(
        children: <Widget>[
          SizedBox(
            width: ColumnasImportacion.casilla,
            child: Tooltip(
              message: 'Marcar o desmarcar todas las visibles',
              child: Checkbox(
                tristate: true,
                value: valor,
                onChanged: marcables.isEmpty
                    ? null
                    : (_) => context.read<ImportacionPersonalCubit>().marcarVisibles(marcar: valor != true),
              ),
            ),
          ),
          const SizedBox(width: ColumnasImportacion.estado, child: Text('ESTADO', style: estilo)),
          const Expanded(flex: ColumnasImportacion.nombre, child: Text('APELLIDOS, NOMBRE', style: estilo)),
          const SizedBox(width: ColumnasImportacion.dni, child: Text('DNI', style: estilo)),
          const SizedBox(width: ColumnasImportacion.telefonos, child: Text('TELÉFONOS', style: estilo)),
          const Expanded(flex: ColumnasImportacion.email, child: Text('E-MAIL', style: estilo)),
          const Expanded(flex: ColumnasImportacion.poblacion, child: Text('POBLACIÓN', style: estilo)),
          const Expanded(flex: ColumnasImportacion.detalle, child: Text('QUÉ SE HARÁ / AVISOS', style: estilo)),
          const SizedBox(width: ColumnasImportacion.editar),
        ],
      ),
    );
  }
}
