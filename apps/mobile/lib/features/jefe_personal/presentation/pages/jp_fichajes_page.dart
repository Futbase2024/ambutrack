import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../cubit/jp_carga_state.dart';
import '../cubit/jp_fichajes_cubit.dart';
import '../widgets/jp_acciones.dart';
import '../widgets/jp_fichaje_card.dart';

/// Jornadas sin cerrar e inicios fuera de base (últimos 7 días) — modo Jefe de Personal
class JpFichajesPage extends StatelessWidget {
  const JpFichajesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JpFichajesCubit>(
      create: (_) => getIt<JpFichajesCubit>()..cargar(),
      child: const Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            AppCabecera(titulo: 'Fichajes', subtitulo: 'Pendientes de revisar · últimos 7 días'),
            Expanded(child: SafeArea(top: false, child: _JpFichajesLista())),
          ],
        ),
      ),
    );
  }
}

class _JpFichajesLista extends StatelessWidget {
  const _JpFichajesLista();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JpFichajesCubit, JpCargaState<List<FichajeJefaturaEntity>>>(
      builder: (BuildContext context, JpCargaState<List<FichajeJefaturaEntity>> state) {
        final JpFichajesCubit cubit = context.read<JpFichajesCubit>();
        final List<FichajeJefaturaEntity>? lista = state.datos;
        if (lista == null && state.cargando) {
          return const AppListSkeleton();
        }
        if (lista == null) {
          return AppErrorState(message: state.error ?? 'No se pudieron cargar los fichajes', onRetry: cubit.cargar);
        }
        if (lista.isEmpty) {
          return const AppEmptyState(icon: Icons.fact_check_outlined, title: 'No hay fichajes por revisar');
        }
        return RefreshIndicator(
          onRefresh: cubit.cargar,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: lista.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (BuildContext context, int i) {
              final FichajeJefaturaEntity f = lista[i];
              return JpFichajeCard(
                fichaje: f,
                onAprobar: () => validarInicioFueraBase(context, cubit, f, aprobar: true),
                onRechazar: () => validarInicioFueraBase(context, cubit, f, aprobar: false),
                onCerrar: () => cerrarJornada(context, cubit, f),
              );
            },
          ),
        );
      },
    );
  }
}
