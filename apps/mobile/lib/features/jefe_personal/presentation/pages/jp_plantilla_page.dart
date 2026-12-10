import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../cubit/jp_plantilla_cubit.dart';
import '../widgets/jp_formato.dart';
import '../widgets/jp_personal_fila.dart';

/// Plantilla con el estado de hoy de cada trabajador — modo Jefe de Personal
class JpPlantillaPage extends StatelessWidget {
  const JpPlantillaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JpPlantillaCubit>(
      create: (_) => getIt<JpPlantillaCubit>()..cargar(),
      child: const ColoredBox(
        color: AppColors.surface,
        child: Column(
          children: <Widget>[
            AppCabecera(
              titulo: 'Plantilla',
              mostrarAtras: false,
              acciones: <Widget>[SelectorModoChip()],
              inferior: _JpPlantillaFiltros(),
            ),
            Expanded(child: _JpPlantillaLista()),
          ],
        ),
      ),
    );
  }
}

class _JpPlantillaFiltros extends StatelessWidget {
  const _JpPlantillaFiltros();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JpPlantillaCubit, JpPlantillaState>(
      builder: (BuildContext context, JpPlantillaState state) {
        final JpPlantillaCubit cubit = context.read<JpPlantillaCubit>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextField(
              onChanged: cubit.buscar,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o categoría',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                filled: true,
                fillColor: AppColors.surfaceCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[
                for (final EstadoPersonalHoy e in EstadoPersonalHoy.values)
                  FilterChip(
                    label: Text('${JpFormato.etiquetaPersonal(e)} (${state.contar(e)})'),
                    selected: state.filtro == e,
                    onSelected: (_) => cubit.filtrar(e),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _JpPlantillaLista extends StatelessWidget {
  const _JpPlantillaLista();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JpPlantillaCubit, JpPlantillaState>(
      builder: (BuildContext context, JpPlantillaState state) {
        final JpPlantillaCubit cubit = context.read<JpPlantillaCubit>();
        if (state.carga.cargando && state.carga.datos == null) {
          return const AppListSkeleton(items: 6, itemHeight: 64);
        }
        if (state.carga.datos == null) {
          return AppErrorState(message: state.carga.error ?? 'No se pudo cargar la plantilla', onRetry: cubit.cargar);
        }
        final List<PersonalEstadoEntity> lista = state.visibles;
        if (lista.isEmpty) {
          return const AppEmptyState(icon: Icons.person_search_rounded, title: 'Sin resultados');
        }
        return RefreshIndicator(
          onRefresh: cubit.cargar,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: lista.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int i) => JpPersonalFila(
              personal: lista[i],
              onTap: () => context.push('/jefe-personal/plantilla/ficha', extra: lista[i]),
            ),
          ),
        );
      },
    );
  }
}
