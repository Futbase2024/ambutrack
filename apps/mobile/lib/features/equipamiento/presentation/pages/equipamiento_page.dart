import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../vehiculo/presentation/bloc/vehiculo_asignado/vehiculo_asignado_bloc.dart';
import '../../../vehiculo/presentation/bloc/vehiculo_asignado/vehiculo_asignado_event.dart';
import '../../../vehiculo/presentation/bloc/vehiculo_asignado/vehiculo_asignado_state.dart';
import '../bloc/equipamiento_bloc.dart';
import '../bloc/equipamiento_event.dart';
import '../bloc/equipamiento_state.dart';
import '../widgets/equipamiento_lista.dart';

/// Dotación (equipamiento + documentación) del vehículo asignado al técnico
class EquipamientoPage extends StatelessWidget {
  const EquipamientoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<VehiculoAsignadoBloc>(
          create: (BuildContext _) => getIt<VehiculoAsignadoBloc>()..add(const LoadVehiculoAsignado()),
        ),
        BlocProvider<EquipamientoBloc>(create: (BuildContext _) => getIt<EquipamientoBloc>()),
      ],
      child: const _EquipamientoView(),
    );
  }
}

class _EquipamientoView extends StatelessWidget {
  const _EquipamientoView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<VehiculoAsignadoBloc, VehiculoAsignadoState>(
      listener: (BuildContext context, VehiculoAsignadoState state) {
        if (state is VehiculoAsignadoLoaded) {
          debugPrint('🧰 Equipamiento: cargando dotación de ${state.vehiculo.matricula}');
          context.read<EquipamientoBloc>().add(EquipamientoLoadRequested(state.vehiculo.id));
        }
      },
      child: const Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            _Cabecera(),
            Expanded(child: SafeArea(top: false, child: _Contenido())),
          ],
        ),
      ),
    );
  }
}

/// Cabecera con la matrícula del vehículo asignado cuando ya se conoce
class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    final VehiculoAsignadoState state = context.watch<VehiculoAsignadoBloc>().state;
    return AppCabecera(
      titulo: 'Equipamiento',
      subtitulo: state is VehiculoAsignadoLoaded ? 'Ambulancia ${state.vehiculo.matricula}' : null,
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido();

  @override
  Widget build(BuildContext context) {
    final VehiculoAsignadoState vState = context.watch<VehiculoAsignadoBloc>().state;
    if (vState is VehiculoAsignadoEmpty) {
      return const AppEmptyState(
        icon: Icons.no_transfer_rounded,
        title: 'Sin vehículo asignado',
        message: 'No tienes un vehículo asignado en tu turno de hoy.',
      );
    }
    if (vState is VehiculoAsignadoError) {
      return AppErrorState(title: 'Error', message: vState.message);
    }
    if (vState is! VehiculoAsignadoLoaded) return const AppListSkeleton();
    return BlocBuilder<EquipamientoBloc, EquipamientoState>(
      builder: (BuildContext context, EquipamientoState state) {
        void recargar() => context.read<EquipamientoBloc>().add(EquipamientoLoadRequested(vState.vehiculo.id));
        if (state.status == EquipamientoStatus.failure && state.lineas.isEmpty) {
          return AppErrorState(title: 'Error al cargar', message: state.error ?? '', onRetry: recargar);
        }
        if (state.status != EquipamientoStatus.loaded && state.lineas.isEmpty) return const AppListSkeleton();
        if (state.lineas.isEmpty) {
          return const AppEmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'Sin plantilla de equipamiento',
            message: 'Este vehículo todavía no tiene dotación asignada para su tipo.',
          );
        }
        return EquipamientoLista(lineas: state.lineas, onRefresh: () async => recargar());
      },
    );
  }
}
