import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../cubit/jp_cuadrante_cubit.dart';
import '../widgets/jp_formato.dart';
import '../widgets/jp_franja_card.dart';

/// Cuadrante del día por franjas (consulta) — modo Jefe de Personal
class JpCuadrantePage extends StatelessWidget {
  const JpCuadrantePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JpCuadranteCubit>(
      create: (_) => getIt<JpCuadranteCubit>()..cargar(),
      child: const ColoredBox(
        color: AppColors.surface,
        child: Column(
          children: <Widget>[
            AppCabecera(
              titulo: 'Cuadrante',
              mostrarAtras: false,
              acciones: <Widget>[SelectorModoChip()],
              inferior: _JpSelectorDia(),
            ),
            Expanded(child: _JpCuadranteLista()),
          ],
        ),
      ),
    );
  }
}

class _JpSelectorDia extends StatelessWidget {
  const _JpSelectorDia();

  Future<void> _elegir(BuildContext context, DateTime actual) async {
    final JpCuadranteCubit cubit = context.read<JpCuadranteCubit>();
    final DateTime? f = await showDatePicker(
      context: context,
      initialDate: actual,
      firstDate: DateTime(actual.year - 1),
      lastDate: DateTime(actual.year + 1, 12, 31),
    );
    if (f != null) {
      await cubit.cargar(DateTime(f.year, f.month, f.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime fecha = context.select((JpCuadranteCubit c) => c.state.fecha);
    final JpCuadranteCubit cubit = context.read<JpCuadranteCubit>();
    return Row(
      children: <Widget>[
        IconButton(
          tooltip: 'Día anterior',
          onPressed: () => cubit.moverDias(-1),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: TextButton.icon(
            onPressed: () => _elegir(context, fecha),
            icon: const Icon(Icons.calendar_today_rounded, size: 18),
            label: Text(
              JpFormato.diaLargo(fecha),
              style: AppTextStyles.subtitle.copyWith(color: AppColors.primary),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Día siguiente',
          onPressed: () => cubit.moverDias(1),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _JpCuadranteLista extends StatelessWidget {
  const _JpCuadranteLista();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JpCuadranteCubit, JpCuadranteState>(
      builder: (BuildContext context, JpCuadranteState state) {
        final JpCuadranteCubit cubit = context.read<JpCuadranteCubit>();
        final List<CoberturaFranjaEntity>? franjas = state.carga.datos;
        if (state.carga.cargando) {
          return const AppListSkeleton(items: 3, itemHeight: 140);
        }
        if (franjas == null) {
          return AppErrorState(message: state.carga.error ?? 'No se pudo cargar el cuadrante', onRetry: cubit.cargar);
        }
        if (franjas.every((CoberturaFranjaEntity f) => f.requerido == 0 && f.turnos.isEmpty)) {
          return const AppEmptyState(icon: Icons.event_available_rounded, title: 'Sin turnos ni dotaciones este día');
        }
        return RefreshIndicator(
          onRefresh: cubit.cargar,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: franjas.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (BuildContext context, int i) => JpFranjaCard(franja: franjas[i]),
          ),
        );
      },
    );
  }
}
