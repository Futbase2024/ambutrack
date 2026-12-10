import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../../core/widgets/states/app_error_state.dart';
import '../../../../core/widgets/states/app_list_skeleton.dart';
import '../cubit/jp_solicitudes_cubit.dart';
import '../widgets/jp_acciones.dart';
import '../widgets/jp_solicitud_card.dart';

/// Solicitudes de vacaciones y ausencias — modo Jefe de Personal
class JpSolicitudesPage extends StatelessWidget {
  const JpSolicitudesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JpSolicitudesCubit>(
      create: (_) => getIt<JpSolicitudesCubit>()..cargar(),
      child: const _JpSolicitudesVista(),
    );
  }
}

class _JpSolicitudesVista extends StatelessWidget {
  const _JpSolicitudesVista();

  @override
  Widget build(BuildContext context) {
    final EstadoSolicitudPersonal estado = context.select((JpSolicitudesCubit c) => c.state.estado);
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          AppCabecera(
            titulo: 'Solicitudes',
            mostrarAtras: false,
            acciones: const <Widget>[SelectorModoChip()],
            inferior: SegmentedButton<EstadoSolicitudPersonal>(
              showSelectedIcon: false,
              segments: const <ButtonSegment<EstadoSolicitudPersonal>>[
                ButtonSegment<EstadoSolicitudPersonal>(value: EstadoSolicitudPersonal.pendiente, label: Text('Pendientes')),
                ButtonSegment<EstadoSolicitudPersonal>(value: EstadoSolicitudPersonal.aprobada, label: Text('Aprobadas')),
                ButtonSegment<EstadoSolicitudPersonal>(value: EstadoSolicitudPersonal.rechazada, label: Text('Rechazadas')),
              ],
              selected: <EstadoSolicitudPersonal>{estado},
              onSelectionChanged: (Set<EstadoSolicitudPersonal> s) => context.read<JpSolicitudesCubit>().cargar(s.first),
            ),
          ),
          const Expanded(child: _JpSolicitudesLista()),
        ],
      ),
    );
  }
}

class _JpSolicitudesLista extends StatelessWidget {
  const _JpSolicitudesLista();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JpSolicitudesCubit, JpSolicitudesState>(
      builder: (BuildContext context, JpSolicitudesState state) {
        final JpSolicitudesCubit cubit = context.read<JpSolicitudesCubit>();
        final List<SolicitudPersonalEntity>? lista = state.carga.datos;
        if (state.carga.cargando && lista == null) {
          return const AppListSkeleton();
        }
        if (lista == null) {
          return AppErrorState(message: state.carga.error ?? 'No se pudieron cargar', onRetry: cubit.cargar);
        }
        if (lista.isEmpty) {
          return const AppEmptyState(icon: Icons.inbox_outlined, title: 'No hay solicitudes en este estado');
        }
        final bool pendientes = state.estado == EstadoSolicitudPersonal.pendiente;
        return RefreshIndicator(
          onRefresh: cubit.cargar,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: lista.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (BuildContext context, int i) {
              final SolicitudPersonalEntity s = lista[i];
              return JpSolicitudCard(
                solicitud: s,
                procesando: state.procesandoId == s.id,
                onAprobar: pendientes ? () => aprobarSolicitud(context, cubit, s) : null,
                onRechazar: pendientes ? () => rechazarSolicitud(context, cubit, s) : null,
              );
            },
          ),
        );
      },
    );
  }
}
