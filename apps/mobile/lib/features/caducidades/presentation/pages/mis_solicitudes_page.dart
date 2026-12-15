import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../cubit/mis_solicitudes_cubit.dart';
import '../widgets/lista/solicitud_reposicion_tarjeta.dart';

/// Solicitudes de reposición del usuario y su estado (pendiente, servida, rechazada, anulada)
class MisSolicitudesPage extends StatelessWidget {
  const MisSolicitudesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthState auth = context.read<AuthBloc>().state;
    final String usuarioId = auth is AuthAuthenticated ? auth.user.id : '';
    return BlocProvider<MisSolicitudesCubit>(
      create: (_) => MisSolicitudesCubit(repository: getIt(), usuarioId: usuarioId)..cargar(),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          title: const Text('Mis solicitudes'),
          backgroundColor: AppColors.surfaceCard,
          foregroundColor: AppColors.onSurface,
          elevation: 0,
        ),
        body: const SafeArea(top: false, child: _Lista()),
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MisSolicitudesCubit, MisSolicitudesState>(
      builder: (BuildContext context, MisSolicitudesState state) {
        final MisSolicitudesCubit cubit = context.read<MisSolicitudesCubit>();
        final String? error = state.error;
        if (state.cargando) {
          return const AppListSkeleton();
        }
        if (error != null) {
          return AppErrorState(title: 'Error', message: error, onRetry: cubit.cargar);
        }
        if (state.solicitudes.isEmpty) {
          return const AppEmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'Sin solicitudes',
            message: 'Pide material desde "Pedir material" en Mi vehículo o desde el detalle de Caducidades.',
          );
        }
        return RefreshIndicator(
          onRefresh: cubit.cargar,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: state.solicitudes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (BuildContext context, int i) {
              final SolicitudReposicionEntity s = state.solicitudes[i];
              return SolicitudReposicionTarjeta(
                solicitud: s,
                onAnular: s.pendiente ? () => _anular(context, cubit, s) : null,
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _anular(BuildContext context, MisSolicitudesCubit cubit, SolicitudReposicionEntity s) async {
    final bool? ok = await showProfessionalConfirmDialog(
      context,
      title: '¿Anular solicitud?',
      message: 'Se anulará la solicitud de ${s.cantidad} uds de ${(s.productoNombre ?? 'material').toUpperCase()}.',
      icon: Icons.cancel_outlined,
      iconColor: AppColors.error,
      confirmLabel: 'Anular',
      cancelLabel: 'Volver',
    );
    if (ok != true) {
      return;
    }
    final String? error = await cubit.anular(s.id);
    if (!context.mounted) {
      return;
    }
    await showProfessionalResultDialog(
      context,
      title: error == null ? 'Solicitud anulada' : 'Error',
      message: error ?? 'La solicitud ya no llegará al almacén.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }
}
