import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../../core/widgets/states/states.dart';
import '../../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../auth/presentation/bloc/auth_state.dart';
import '../../bloc/incidencias/incidencias_bloc.dart';
import '../../bloc/incidencias/incidencias_state.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_bloc.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_event.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_state.dart';
import '../../widgets/incidencias/incidencia_form.dart';

/// Página para reportar una nueva incidencia del vehículo.
class ReportarIncidenciaPage extends StatelessWidget {
  const ReportarIncidenciaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) {
      return const Scaffold(
        body: SafeArea(
          child: AppErrorState(
            title: 'Sesión no válida',
            message: 'Usuario no autenticado. Vuelve a iniciar sesión.',
          ),
        ),
      );
    }

    final userId = authState.personal?.id ?? authState.user.id;

    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => getIt<IncidenciasBloc>()),
        BlocProvider(
          create: (context) => VehiculoAsignadoBloc(userId: userId)..add(const LoadVehiculoAsignado()),
        ),
      ],
      child: const _ReportarIncidenciaView(),
    );
  }
}

class _ReportarIncidenciaView extends StatelessWidget {
  const _ReportarIncidenciaView();

  void _onEstadoIncidencias(BuildContext context, IncidenciasState state) {
    if (state is IncidenciaCreated) {
      showProfessionalResultDialog(
        context,
        title: state.sinConexion ? 'Incidencia guardada sin conexión' : 'Incidencia Reportada',
        message: state.sinConexion
            ? 'No hay cobertura. La incidencia se ha guardado en el móvil y se enviará automáticamente '
                'al recuperar la conexión; entonces se avisará al equipo de mantenimiento.'
            : 'El equipo de mantenimiento ha sido notificado y se pondrá en contacto contigo lo antes posible.',
        icon: state.sinConexion ? Icons.cloud_upload_outlined : Icons.check_circle_outline,
        iconColor: state.sinConexion ? AppColors.warning : AppColors.success,
        onClose: () {
          if (context.mounted) Navigator.of(context).pop();
        },
      );
    } else if (state is IncidenciasError) {
      showProfessionalResultDialog(
        context,
        title: 'No se pudo reportar',
        message: state.message,
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
          title: const Text('Reportar Incidencia'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: BlocListener<IncidenciasBloc, IncidenciasState>(
          listener: _onEstadoIncidencias,
          child: BlocBuilder<VehiculoAsignadoBloc, VehiculoAsignadoState>(
            builder: (context, vehiculoState) => switch (vehiculoState) {
              VehiculoAsignadoLoaded(:final vehiculo) => IncidenciaForm(matricula: vehiculo.matricula),
              VehiculoAsignadoEmpty() => const AppEmptyState(
                  icon: Icons.info_outline,
                  title: 'No tienes un vehículo asignado',
                  message: 'No tienes un turno activo hoy con un vehículo asignado. Contacta con tu coordinador.',
                ),
              VehiculoAsignadoError(:final message) => AppErrorState(
                  title: 'Error al cargar vehículo',
                  message: message,
                  onRetry: () => context.read<VehiculoAsignadoBloc>().add(const RefreshVehiculoAsignado()),
                ),
              _ => const AppListSkeleton(items: 5, itemHeight: 64),
            },
          ),
        ),
      ),
    );
  }
}
