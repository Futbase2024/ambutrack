import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../checklist_ambulancia/presentation/cubit/vehiculo_asignado_cubit.dart';
import '../../../checklist_ambulancia/presentation/widgets/cargando_mensaje_view.dart';
import '../bloc/caducidades_bloc.dart';
import '../bloc/caducidades_event.dart';
import '../bloc/caducidades_state.dart';
import '../widgets/caducidades_loaded_view.dart';

const String _tituloPagina = 'Control de Caducidades';

/// Página de Control de Caducidades
///
/// Muestra los items con caducidad del vehículo asignado al usuario.
/// La resolución del vehículo la hace [VehiculoAsignadoCubit].
class CaducidadesPage extends StatelessWidget {
  const CaducidadesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<VehiculoAsignadoCubit>(
      create: (BuildContext ctx) {
        final AuthState authState = ctx.read<AuthBloc>().state;
        final String? personalId = authState is AuthAuthenticated ? authState.personal?.id : null;
        return VehiculoAsignadoCubit(repository: getIt())..buscar(personalId);
      },
      child: BlocBuilder<VehiculoAsignadoCubit, VehiculoAsignadoState>(
        builder: (context, state) {
          return switch (state) {
            VehiculoAsignadoBuscando() => const _CaducidadesScaffold(body: CargandoMensajeView()),
            VehiculoAsignadoResuelto(vehiculoId: null) => const _CaducidadesScaffold(
                body: AppEmptyState(
                  icon: Icons.local_shipping_outlined,
                  title: 'Sin vehículo asignado',
                  message: 'No tienes un vehículo asignado para hoy. Contacta con tu coordinador.',
                ),
              ),
            VehiculoAsignadoResuelto(:final String vehiculoId) => BlocProvider<CaducidadesBloc>(
                create: (_) => getIt<CaducidadesBloc>()..add(CaducidadesEvent.started(vehiculoId: vehiculoId)),
                child: const _CaducidadesPageContent(),
              ),
          };
        },
      ),
    );
  }
}

/// Scaffold común de la página (AppBar + SafeArea)
class _CaducidadesScaffold extends StatelessWidget {
  const _CaducidadesScaffold({required this.body, this.actions});

  final Widget body;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: AppBar(
        title: const Text(_tituloPagina),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: actions,
      ),
      body: SafeArea(child: body),
    );
  }
}

class _CaducidadesPageContent extends StatelessWidget {
  const _CaducidadesPageContent();

  @override
  Widget build(BuildContext context) {
    return _CaducidadesScaffold(
      actions: [
        IconButton(
          tooltip: 'Actualizar',
          icon: const Icon(Icons.refresh),
          onPressed: () => context.read<CaducidadesBloc>().add(const CaducidadesEvent.refrescar()),
        ),
      ],
      body: BlocConsumer<CaducidadesBloc, CaducidadesState>(
        listener: _onEstado,
        builder: (context, state) {
          return state.when(
            initial: () => const AppListSkeleton(),
            loading: () => const AppListSkeleton(),
            loaded: (items, alertas, vehiculoId, filtro, total, ok, proximos, criticos, caducados, refresh) =>
                CaducidadesLoadedView(
              items: items,
              totalItems: total,
              itemsOk: ok,
              itemsProximos: proximos,
              itemsCriticos: criticos,
              itemsCaducados: caducados,
              filtroActual: filtro,
              vehiculoId: vehiculoId,
            ),
            procesando: (mensaje) => CargandoMensajeView(mensaje: mensaje),
            accionExitosa: (mensaje, vehiculoId) => const AppListSkeleton(),
            error: (mensaje, vehiculoId) => AppErrorState(
              title: 'Error al cargar caducidades',
              message: mensaje,
              onRetry: vehiculoId == null
                  ? null
                  : () => context
                      .read<CaducidadesBloc>()
                      .add(CaducidadesEvent.cargarCaducidades(vehiculoId: vehiculoId)),
            ),
          );
        },
      ),
    );
  }

  /// Muestra el resultado de las acciones con diálogos profesionales
  void _onEstado(BuildContext context, CaducidadesState state) {
    state.maybeWhen(
      accionExitosa: (mensaje, vehiculoId) {
        showProfessionalResultDialog(
          context,
          title: 'Éxito',
          message: mensaje,
          icon: Icons.check_circle_outline,
          iconColor: AppColors.success,
          onClose: () {
            // Recargar datos después de acción exitosa
            if (vehiculoId != null) {
              context.read<CaducidadesBloc>().add(CaducidadesEvent.cargarCaducidades(vehiculoId: vehiculoId));
            }
          },
        );
      },
      error: (mensaje, vehiculoId) {
        showProfessionalResultDialog(
          context,
          title: 'Error',
          message: mensaje,
          icon: Icons.error_outline,
          iconColor: AppColors.error,
        );
      },
      orElse: () {},
    );
  }
}
