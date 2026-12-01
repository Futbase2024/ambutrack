import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/widgets/states/states.dart';
import '../../bloc/caducidades/caducidades_bloc.dart';
import '../../bloc/caducidades/caducidades_event.dart';
import '../../bloc/caducidades/caducidades_state.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_bloc.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_event.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_state.dart';
import '../../widgets/caducidades/caducidad_card.dart';
import '../../widgets/caducidades/caducidades_resumen.dart';
import '../../widgets/common/vehiculo_info_header.dart';

/// Página de control de caducidades del vehículo
class CaducidadesPage extends StatelessWidget {
  const CaducidadesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => getIt<VehiculoAsignadoBloc>()..add(const LoadVehiculoAsignado()),
        ),
        BlocProvider(create: (context) => getIt<CaducidadesBloc>()),
      ],
      child: const _CaducidadesView(),
    );
  }
}

class _CaducidadesView extends StatelessWidget {
  const _CaducidadesView();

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
        title: const Text('Control de Caducidades', style: TextStyle(fontWeight: FontWeight.w600)),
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
            return _CaducidadesContenido(vehiculo: vehiculoState.vehiculo);
          },
        ),
      ),
    );
  }
}

/// Contenido con cabecera, resumen y lista de caducidades del vehículo.
class _CaducidadesContenido extends StatelessWidget {
  const _CaducidadesContenido({required this.vehiculo});

  final VehiculoEntity vehiculo;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CaducidadesBloc, CaducidadesState>(
      builder: (context, state) {
        // Cargar datos si es estado inicial
        if (state is CaducidadesInitial) {
          context.read<CaducidadesBloc>().add(LoadCaducidades(vehiculo.id));
          return const AppListSkeleton();
        }
        return Column(
          children: [
            VehiculoInfoHeader(vehiculo: vehiculo),
            if (state is CaducidadesLoaded)
              CaducidadesResumen(
                vencidos: state.vencidos,
                proximosAVencer: state.proximosAVencer,
                vigentes: state.vigentes,
              ),
            Expanded(child: _CaducidadesCuerpo(state: state, vehiculoId: vehiculo.id)),
          ],
        );
      },
    );
  }
}

/// Lista, estado vacío, carga o error según el estado de caducidades.
class _CaducidadesCuerpo extends StatelessWidget {
  const _CaducidadesCuerpo({required this.state, required this.vehiculoId});

  final CaducidadesState state;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    final CaducidadesState estado = state;
    if (estado is CaducidadesLoading) return const AppListSkeleton(items: 5, itemHeight: 96);
    if (estado is CaducidadesLoaded) {
      if (estado.items.isEmpty) {
        return const AppEmptyState(
          icon: Icons.check_circle_outline,
          title: 'Todo en orden',
          message: 'No hay material con caducidad registrada',
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingMedium),
        itemCount: estado.items.length,
        itemBuilder: (context, index) => CaducidadCard(item: estado.items[index]),
      );
    }
    return AppErrorState(
      message: estado is CaducidadesError ? estado.message : 'Error al cargar caducidades',
      onRetry: () => context.read<CaducidadesBloc>().add(LoadCaducidades(vehiculoId)),
    );
  }
}
