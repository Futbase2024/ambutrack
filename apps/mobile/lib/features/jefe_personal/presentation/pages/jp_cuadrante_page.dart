import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../cubit/jp_cuadrante_cubit.dart';
import '../widgets/jp_acciones.dart';
import '../widgets/jp_candidatos_sheet.dart';
import '../widgets/jp_comunes.dart';
import '../widgets/jp_franja_card.dart';
import '../widgets/jp_semana_vista.dart';
import '../widgets/jp_tira_dias.dart';

/// Cuadrante por día (con asignación de huecos) o por semana — modo Jefe de Personal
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
            _JpCuadranteCabecera(),
            Expanded(child: _JpCuadranteCuerpo()),
          ],
        ),
      ),
    );
  }
}

class _JpCuadranteCabecera extends StatelessWidget {
  const _JpCuadranteCabecera();

  @override
  Widget build(BuildContext context) {
    final JpCuadranteState state = context.watch<JpCuadranteCubit>().state;
    final JpCuadranteCubit cubit = context.read<JpCuadranteCubit>();
    return JpCabeceraPestana(
      titulo: 'Cuadrante',
      accion: JpSegmentos<JpVistaCuadrante>(
        expandir: false,
        opciones: const <JpSegmento<JpVistaCuadrante>>[
          JpSegmento<JpVistaCuadrante>(JpVistaCuadrante.dia, 'Día'),
          JpSegmento<JpVistaCuadrante>(JpVistaCuadrante.semana, 'Semana'),
        ],
        seleccionado: state.vista,
        onCambiar: cubit.cambiarVista,
      ),
      inferior: JpTiraDias(seleccionado: state.fecha, onElegir: cubit.cargar),
    );
  }
}

class _JpCuadranteCuerpo extends StatelessWidget {
  const _JpCuadranteCuerpo();

  @override
  Widget build(BuildContext context) {
    final JpVistaCuadrante vista = context.select((JpCuadranteCubit c) => c.state.vista);
    return vista == JpVistaCuadrante.semana ? const _JpSemana() : const _JpDia();
  }
}

class _JpSemana extends StatelessWidget {
  const _JpSemana();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JpCuadranteCubit, JpCuadranteState>(
      buildWhen: (JpCuadranteState a, JpCuadranteState b) => a.semana != b.semana,
      builder: (BuildContext context, JpCuadranteState state) {
        final JpCuadranteCubit cubit = context.read<JpCuadranteCubit>();
        final List<CoberturaDiaEntity>? dias = state.semana.datos;
        if (dias == null && state.semana.cargando) {
          return const AppListSkeleton(items: 7, itemHeight: 96);
        }
        if (dias == null) {
          return AppErrorState(message: state.semana.error ?? 'No se pudo cargar la semana', onRetry: cubit.cargar);
        }
        return JpSemanaLista(dias: dias, onAbrirDia: cubit.abrirDia, onRefrescar: cubit.cargar);
      },
    );
  }
}

class _JpDia extends StatelessWidget {
  const _JpDia();

  Future<void> _asignar(BuildContext context, CoberturaFranjaEntity franja, HuecoDotacionEntity hueco) async {
    final JpCuadranteCubit cubit = context.read<JpCuadranteCubit>();
    final CandidatoHuecoEntity? c = await elegirCandidatoHueco(
      context,
      fecha: cubit.state.fecha,
      franja: franja,
      hueco: hueco,
    );
    if (c == null || !context.mounted) {
      return;
    }
    await asignarHueco(context, cubit, franja: franja, candidato: c, dotacionId: hueco.dotacionId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JpCuadranteCubit, JpCuadranteState>(
      buildWhen: (JpCuadranteState a, JpCuadranteState b) => a.carga != b.carga || a.fecha != b.fecha,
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
        final DateTime n = DateTime.now();
        final bool editable = !state.fecha.isBefore(DateTime(n.year, n.month, n.day));
        return RefreshIndicator(
          onRefresh: cubit.cargar,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: franjas.length,
            separatorBuilder: (_, _) => const SizedBox(height: 24),
            itemBuilder: (BuildContext context, int i) => JpFranjaSeccion(
              franja: franjas[i],
              onAsignar: editable ? (CoberturaFranjaEntity f, HuecoDotacionEntity h) => _asignar(context, f, h) : null,
            ),
          ),
        );
      },
    );
  }
}
