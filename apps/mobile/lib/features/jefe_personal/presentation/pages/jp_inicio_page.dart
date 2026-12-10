import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../cubit/jp_carga_state.dart';
import '../cubit/jp_resumen_cubit.dart';
import '../widgets/jp_comunes.dart';
import '../widgets/jp_formato.dart';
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

  String _nombre(AuthState s) {
    if (s is! AuthAuthenticated) {
      return '';
    }
    final String? n = s.personal?.nombreCompleto ?? s.user.nombreCompleto;
    return JpFormato.mayus((n ?? '').split(' ').first);
  }

  @override
  Widget build(BuildContext context) {
    final String nombre = _nombre(context.watch<AuthBloc>().state);
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          AppCabecera(
            titulo: nombre.isEmpty ? 'Hola' : 'Hola, $nombre',
            subtitulo: JpFormato.diaLargo(DateTime.now()),
            mostrarAtras: false,
            acciones: const <Widget>[SelectorModoChip()],
          ),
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
    return RefreshIndicator(
      onRefresh: () => context.read<JpResumenCubit>().cargar(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          JpIndicadoresGrid(resumen: resumen),
          const JpSeccionTitulo('Requiere tu atención'),
          JpAtencionCard(resumen: resumen),
          const JpSeccionTitulo('Cobertura de hoy'),
          JpCoberturaHoyCard(cobertura: resumen.cobertura),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => context.push('/jefe-personal/fichajes'),
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Revisar fichajes'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
        ],
      ),
    );
  }
}
