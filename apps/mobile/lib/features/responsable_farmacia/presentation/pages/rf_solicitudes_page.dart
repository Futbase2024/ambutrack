import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../cubit/rf_solicitudes_cubit.dart';
import '../utils/rf_grupo_solicitud.dart';
import '../widgets/rf_solicitud_grupo_card.dart';

/// Bandeja de solicitudes de reposición: Pendientes → Preparadas → Entregadas
class RfSolicitudesPage extends StatelessWidget {
  const RfSolicitudesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RfSolicitudesCubit>(
      create: (_) => getIt<RfSolicitudesCubit>()..cargar(),
      child: const _RfSolicitudesView(),
    );
  }
}

class _RfSolicitudesView extends StatelessWidget {
  const _RfSolicitudesView();

  @override
  Widget build(BuildContext context) {
    final RfSolicitudesCubit cubit = context.read<RfSolicitudesCubit>();
    return BlocBuilder<RfSolicitudesCubit, RfSolicitudesState>(
      builder: (BuildContext context, RfSolicitudesState state) {
        final int pendientes = state.grupos(RfPestanaSolicitudes.pendientes).length;
        return ColoredBox(
          color: AppColors.surface,
          child: Column(
            children: <Widget>[
              AppCabecera(
                titulo: 'Solicitudes',
                mostrarAtras: false,
                acciones: <Widget>[
                  Text('$pendientes pendiente${pendientes == 1 ? '' : 's'}', style: JefaturaTexto.labelSm),
                  const SizedBox(width: 8),
                  const SelectorModoChip(),
                ],
                inferior: _Segmentado(seleccionada: state.pestana, onCambiar: cubit.cambiarPestana),
              ),
              Expanded(child: _Contenido(state: state)),
            ],
          ),
        );
      },
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.state});

  final RfSolicitudesState state;

  static const Map<RfPestanaSolicitudes, String> _vacio = <RfPestanaSolicitudes, String>{
    RfPestanaSolicitudes.pendientes: 'No hay solicitudes pendientes.',
    RfPestanaSolicitudes.preparadas: 'No hay reposiciones preparadas esperando entrega.',
    RfPestanaSolicitudes.entregadas: 'Todavía no hay entregas registradas.',
  };

  @override
  Widget build(BuildContext context) {
    final RfSolicitudesCubit cubit = context.read<RfSolicitudesCubit>();
    final String? error = state.error;
    if (state.cargando) {
      return const AppListSkeleton();
    }
    if (error != null && state.solicitudes.isEmpty) {
      return AppErrorState(message: error, onRetry: cubit.cargar);
    }
    final List<RfGrupoSolicitud> grupos = state.grupos(state.pestana);
    return RefreshIndicator(
      onRefresh: cubit.cargar,
      color: AppColors.primary,
      child: grupos.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: <Widget>[
                const SizedBox(height: 48),
                AppEmptyState(icon: Icons.assignment_turned_in_outlined, title: _vacio[state.pestana]!),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: grupos.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, int i) => RfSolicitudGrupoCard(grupo: grupos[i], pestana: state.pestana),
            ),
    );
  }
}

/// Control segmentado Pendientes / Preparadas / Entregadas
class _Segmentado extends StatelessWidget {
  const _Segmentado({required this.seleccionada, required this.onCambiar});

  final RfPestanaSolicitudes seleccionada;
  final ValueChanged<RfPestanaSolicitudes> onCambiar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: <Widget>[
            for (final RfPestanaSolicitudes p in RfPestanaSolicitudes.values)
              Expanded(
                child: Semantics(
                  selected: p == seleccionada,
                  button: true,
                  child: Material(
                    color: p == seleccionada ? AppColors.surfaceCard : Colors.transparent,
                    elevation: p == seleccionada ? 1 : 0,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onCambiar(p),
                      child: SizedBox(
                        height: 40,
                        child: Center(
                          child: Text(
                            p.etiqueta,
                            style: JefaturaTexto.labelMd.copyWith(
                              color: p == seleccionada ? AppColors.primary : AppColors.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
