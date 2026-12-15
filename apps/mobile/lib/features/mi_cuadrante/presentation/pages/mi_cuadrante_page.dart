import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../data/repositories/mi_cuadrante_repository_impl.dart';
import '../cubit/mi_cuadrante_cubit.dart';
import '../cubit/mi_cuadrante_state.dart';
import '../widgets/mi_cuadrante_barra_periodo.dart';
import '../widgets/mi_cuadrante_vista_anio.dart';
import '../widgets/mi_cuadrante_vista_mes.dart';
import '../widgets/mi_cuadrante_vista_semana.dart';

/// Mi cuadrante: turnos del trabajador por semana, mes o año
class MiCuadrantePage extends StatelessWidget {
  const MiCuadrantePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthState auth = context.read<AuthBloc>().state;
    final String? idPersonal = auth is AuthAuthenticated ? auth.personal?.id : null;
    final String? nombre = auth is AuthAuthenticated ? auth.personal?.nombreCompleto.toUpperCase() : null;
    if (idPersonal == null) {
      return const _MiCuadranteSinFicha();
    }
    return BlocProvider<MiCuadranteCubit>(
      create: (_) => MiCuadranteCubit(MiCuadranteRepositoryImpl(), idPersonal: idPersonal)..cargar(),
      child: _MiCuadranteView(nombre: nombre),
    );
  }
}

class _MiCuadranteView extends StatelessWidget {
  const _MiCuadranteView({required this.nombre});

  final String? nombre;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          AppCabecera(titulo: 'Mi cuadrante', subtitulo: nombre),
          const Expanded(child: SafeArea(top: false, child: _Contenido())),
        ],
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido();

  @override
  Widget build(BuildContext context) {
    final MiCuadranteCubit cubit = context.read<MiCuadranteCubit>();
    return BlocBuilder<MiCuadranteCubit, MiCuadranteState>(
      builder: (BuildContext context, MiCuadranteState state) => Column(
        children: <Widget>[
          MiCuadranteBarraPeriodo(state: state),
          const Divider(height: 1, color: AppColors.outline),
          Expanded(
            child: switch (state.status) {
              MiCuadranteStatus.cargando => const AppListSkeleton(itemHeight: 84),
              MiCuadranteStatus.error => AppErrorState(
                  title: 'No se pudo cargar tu cuadrante',
                  message: state.error ?? 'Inténtalo de nuevo.',
                  onRetry: cubit.cargar,
                ),
              MiCuadranteStatus.listo => switch (state.vista) {
                  VistaCuadrante.semana => MiCuadranteVistaSemana(state: state, onRefrescar: cubit.cargar),
                  VistaCuadrante.mes => MiCuadranteVistaMes(state: state, onRefrescar: cubit.cargar),
                  VistaCuadrante.anio => MiCuadranteVistaAnio(
                      state: state,
                      onRefrescar: cubit.cargar,
                      onAbrirMes: cubit.verMes,
                    ),
                },
            },
          ),
        ],
      ),
    );
  }
}

/// Sin ficha de personal vinculada no hay turnos que mostrar
class _MiCuadranteSinFicha extends StatelessWidget {
  const _MiCuadranteSinFicha();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          AppCabecera(titulo: 'Mi cuadrante'),
          Expanded(
            child: SafeArea(
              top: false,
              child: AppEmptyState(
                icon: Icons.person_off_outlined,
                title: 'Sin ficha de personal',
                message: 'Tu usuario no está vinculado a una ficha de personal. Avisa a tu jefe de personal.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
