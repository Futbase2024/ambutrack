import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../cubit/jp_carga_state.dart';
import '../cubit/jp_fichajes_cubit.dart';
import '../widgets/jp_acciones.dart';
import '../widgets/jp_comunes.dart';
import '../widgets/jp_correccion_card.dart';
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
            _JpFichajesCabecera(),
            Expanded(child: SafeArea(top: false, child: _JpFichajesLista())),
          ],
        ),
      ),
    );
  }
}

class _JpFichajesCabecera extends StatelessWidget {
  const _JpFichajesCabecera();

  @override
  Widget build(BuildContext context) {
    final int? total = context.select((JpFichajesCubit c) => c.state.datos?.pendientes.length);
    return AppCabecera(
      titulo: 'Control de fichajes',
      subtitulo: 'Pendientes y corregidos · últimos 7 días',
      acciones: <Widget>[
        if (total != null && total > 0)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              total == 1 ? '1 incidencia' : '$total incidencias',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.warning,
                fontWeight: FontWeight.w600,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    );
  }
}

class _JpFichajesLista extends StatelessWidget {
  const _JpFichajesLista();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JpFichajesCubit, JpCargaState<JpFichajesDatos>>(
      builder: (BuildContext context, JpCargaState<JpFichajesDatos> state) {
        final JpFichajesCubit cubit = context.read<JpFichajesCubit>();
        final JpFichajesDatos? d = state.datos;
        if (d == null && state.cargando) {
          return const AppListSkeleton();
        }
        if (d == null) {
          return AppErrorState(message: state.error ?? 'No se pudieron cargar los fichajes', onRetry: cubit.cargar);
        }
        if (d.vacio) {
          return const AppEmptyState(icon: Icons.fact_check_outlined, title: 'No hay fichajes por revisar');
        }
        return RefreshIndicator(
          onRefresh: cubit.cargar,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: <Widget>[
              for (final FichajeJefaturaEntity f in d.pendientes) ...<Widget>[
                JpFichajeCard(
                  fichaje: f,
                  onAprobar: () => validarInicioFueraBase(context, cubit, f, aprobar: true),
                  onRechazar: () => validarInicioFueraBase(context, cubit, f, aprobar: false),
                  onCorregir: () => corregirFichaje(context, cubit, f),
                ),
                const SizedBox(height: 12),
              ],
              if (d.correcciones.isNotEmpty) ...<Widget>[
                const JpSeccionTitulo('Corregidos'),
                for (final CorreccionFichajeEntity c in d.correcciones) ...<Widget>[
                  JpCorreccionCard(correccion: c),
                  const SizedBox(height: 12),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}
