import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../cubit/jp_carga_state.dart';
import '../cubit/jp_resumen_cubit.dart';
import '../widgets/jp_comunes.dart';
import '../widgets/jp_inicio_cabecera.dart';
import '../widgets/jp_inicio_secciones.dart';

/// Inicio — modo Jefe de Personal
class JpInicioPage extends StatelessWidget {
  const JpInicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JpResumenCubit>(
      create: (_) => getIt<JpResumenCubit>()..cargar(),
      child: const _JpInicioVista(),
    );
  }
}

class _JpInicioVista extends StatelessWidget {
  const _JpInicioVista();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          const JpInicioCabecera(),
          Expanded(
            child: BlocBuilder<JpResumenCubit, JpCargaState<ResumenJefePersonalEntity>>(
              builder: (BuildContext context, JpCargaState<ResumenJefePersonalEntity> state) {
                final ResumenJefePersonalEntity? r = state.datos;
                if (r == null && state.cargando) {
                  return const AppListSkeleton(items: 4, itemHeight: 90);
                }
                if (r == null) {
                  return AppErrorState(
                    message: state.error ?? 'No se pudo cargar el resumen',
                    onRetry: () => context.read<JpResumenCubit>().cargar(),
                  );
                }
                return _JpInicioContenido(resumen: r);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _JpInicioContenido extends StatelessWidget {
  const _JpInicioContenido({required this.resumen});

  final ResumenJefePersonalEntity resumen;

  @override
  Widget build(BuildContext context) {
    final int avisos = resumen.solicitudes.length + resumen.fichajes.length + resumen.documentos.length;
    return RefreshIndicator(
      onRefresh: () => context.read<JpResumenCubit>().cargar(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          JpIndicadoresGrid(resumen: resumen),
          JpSeccionTitulo('Requiere tu atención', detalle: avisos == 1 ? '1 aviso' : '$avisos avisos'),
          JpAtencionCard(resumen: resumen),
          const JpSeccionTitulo('Cobertura de hoy'),
          JpCoberturaHoyCard(cobertura: resumen.cobertura),
        ],
      ),
    );
  }
}
