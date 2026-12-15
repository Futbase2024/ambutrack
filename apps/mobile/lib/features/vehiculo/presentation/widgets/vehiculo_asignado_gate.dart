import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../checklist_ambulancia/presentation/cubit/vehiculo_asignado_cubit.dart';

/// Resuelve el vehículo asignado hoy al usuario y construye [builder] con su id
///
/// Mientras busca muestra un esqueleto; sin vehículo, un estado vacío. [envoltorio] coloca el
/// cuerpo en la estructura de la página (cabecera, SafeArea…) en los estados de espera y vacío.
class VehiculoAsignadoGate extends StatelessWidget {
  const VehiculoAsignadoGate({super.key, required this.builder, required this.envoltorio});

  final Widget Function(BuildContext context, String vehiculoId) builder;
  final Widget Function(Widget cuerpo) envoltorio;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<VehiculoAsignadoCubit>(
      create: (BuildContext ctx) {
        final AuthState authState = ctx.read<AuthBloc>().state;
        final String? personalId = authState is AuthAuthenticated ? authState.personal?.id : null;
        return VehiculoAsignadoCubit(repository: getIt())..buscar(personalId);
      },
      child: BlocBuilder<VehiculoAsignadoCubit, VehiculoAsignadoState>(
        builder: (BuildContext context, VehiculoAsignadoState state) => switch (state) {
          VehiculoAsignadoBuscando() => envoltorio(const AppListSkeleton()),
          VehiculoAsignadoResuelto(vehiculoId: null) => envoltorio(
              const AppEmptyState(
                icon: Icons.local_shipping_outlined,
                title: 'Sin vehículo asignado',
                message: 'No tienes un vehículo asignado para hoy. Contacta con tu coordinador.',
              ),
            ),
          VehiculoAsignadoResuelto(:final String vehiculoId) => builder(context, vehiculoId),
        },
      ),
    );
  }
}
