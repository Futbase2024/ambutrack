import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../cubit/jp_plantilla_cubit.dart';
import '../widgets/jp_comunes.dart';
import '../widgets/jp_personal_fila.dart';
import '../widgets/jp_plantilla_filtros.dart';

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
            _JpPlantillaCabecera(),
            Expanded(child: _JpPlantillaLista()),
          ],
        ),
      ),
    );
  }
}

class _JpPlantillaCabecera extends StatelessWidget {
  const _JpPlantillaCabecera();

  @override
  Widget build(BuildContext context) {
    final int? total = context.select((JpPlantillaCubit c) => c.state.carga.datos?.length);
    return JpCabeceraPestana(
      titulo: 'Plantilla',
      contador: total == null ? null : (total == 1 ? '1 trabajador' : '$total trabajadores'),
      inferior: const JpPlantillaFiltros(),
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
