import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/widgets/states/states.dart';
import '../../bloc/checklist/checklist_bloc.dart';
import '../../bloc/checklist/checklist_event.dart';
import '../../bloc/checklist/checklist_state.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_bloc.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_event.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_state.dart';
import '../../widgets/common/vehiculo_info_header.dart';
import '../../widgets/historial/historial_checklist_card.dart';
import '../../widgets/historial/historial_filtro_tipo.dart';

/// Página de historial de revisiones del vehículo
class HistorialPage extends StatelessWidget {
  const HistorialPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => getIt<VehiculoAsignadoBloc>()..add(const LoadVehiculoAsignado()),
        ),
        BlocProvider(create: (context) => getIt<ChecklistBloc>()),
      ],
      child: const _HistorialView(),
    );
  }
}

class _HistorialView extends StatelessWidget {
  const _HistorialView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Volver',
          onPressed: () => context.pop(),
        ),
        title: const Text('Historial de Revisiones', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: BlocBuilder<VehiculoAsignadoBloc, VehiculoAsignadoState>(
          builder: (context, vehiculoState) {
            if (vehiculoState is VehiculoAsignadoLoading) return const AppListSkeleton();
            if (vehiculoState is! VehiculoAsignadoLoaded) {
              return AppErrorState(
                message: vehiculoState is VehiculoAsignadoError
                    ? vehiculoState.message
                    : 'No se pudo cargar información del vehículo',
                onRetry: () => context.read<VehiculoAsignadoBloc>().add(const RefreshVehiculoAsignado()),
              );
            }
            return _HistorialContenido(vehiculo: vehiculoState.vehiculo);
          },
        ),
      ),
    );
  }
}

/// Contenido del historial: carga los checklists del vehículo y los filtra.
class _HistorialContenido extends StatefulWidget {
  const _HistorialContenido({required this.vehiculo});

  final VehiculoEntity vehiculo;

  @override
  State<_HistorialContenido> createState() => _HistorialContenidoState();
}

class _HistorialContenidoState extends State<_HistorialContenido> {
  TipoChecklist? _filtroTipo;

  void _cargarHistorial() {
    context.read<ChecklistBloc>().add(LoadChecklistHistory(widget.vehiculo.id));
  }

  @override
  Widget build(BuildContext context) {
    // Cargar historial si aún no está cargado
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.read<ChecklistBloc>().state is! ChecklistHistoryLoaded) {
        _cargarHistorial();
      }
    });

    return BlocBuilder<ChecklistBloc, ChecklistState>(
      builder: (context, checklistState) {
        if (checklistState is ChecklistError) {
          return AppErrorState(message: checklistState.message, onRetry: _cargarHistorial);
        }
        if (checklistState is! ChecklistHistoryLoaded) return const AppListSkeleton();

        final List<ChecklistVehiculoEntity> checklists = _filtroTipo == null
            ? checklistState.checklists
            : checklistState.checklists.where((c) => c.tipo == _filtroTipo).toList();

        return Column(
          children: [
            VehiculoInfoHeader(vehiculo: widget.vehiculo),
            HistorialFiltroTipo(
              filtroSeleccionado: _filtroTipo,
              onChanged: (tipo) => setState(() => _filtroTipo = tipo),
            ),
            Expanded(
              child: checklists.isEmpty
                  ? _HistorialVacio(tipoFiltrado: _filtroTipo)
                  : ListView.builder(
                      padding: const EdgeInsets.all(AppSizes.paddingMedium),
                      itemCount: checklists.length,
                      itemBuilder: (context, index) => HistorialChecklistCard(checklist: checklists[index]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Estado vacío del historial (general o del tipo filtrado).
class _HistorialVacio extends StatelessWidget {
  const _HistorialVacio({this.tipoFiltrado});

  final TipoChecklist? tipoFiltrado;

  @override
  Widget build(BuildContext context) {
    final TipoChecklist? tipo = tipoFiltrado;
    return AppEmptyState(
      icon: Icons.history,
      title: tipo == null ? 'Sin historial' : 'Sin historial de ${tipo.nombre.toLowerCase()}',
      message: tipo == null
          ? 'Aún no se han realizado checklists en este vehículo'
          : 'No hay checklists del tipo seleccionado',
    );
  }
}
