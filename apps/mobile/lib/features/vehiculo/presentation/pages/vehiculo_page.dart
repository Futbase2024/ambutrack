import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/vehiculo_asignado/vehiculo_asignado_bloc.dart';
import '../bloc/vehiculo_asignado/vehiculo_asignado_event.dart';
import '../bloc/vehiculo_asignado/vehiculo_asignado_state.dart';
import '../widgets/mi_vehiculo/vehiculo_accesos.dart';
import '../widgets/mi_vehiculo/vehiculo_cabecera.dart';
import '../widgets/mi_vehiculo/vehiculo_mensaje_card.dart';
import '../widgets/mi_vehiculo/vehiculo_placa_card.dart';
import '../widgets/mi_vehiculo/vehiculo_vencimientos.dart';

/// Pestaña "Mi vehículo" (rediseño Stitch)
///
/// Vehículo asignado en el turno de hoy, vencimientos (ITV, revisión, seguro)
/// y accesos a checklist, historial, equipamiento, caducidades y averías.
class VehiculoPage extends StatelessWidget {
  const VehiculoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        if (authState is! AuthAuthenticated) {
          WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/login'));
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final String userId = authState.personal?.id ?? authState.user.id;
        return BlocProvider(
          create: (_) => VehiculoAsignadoBloc(userId: userId)..add(const LoadVehiculoAsignado()),
          child: const _VehiculoPageContent(),
        );
      },
    );
  }
}

class _VehiculoPageContent extends StatelessWidget {
  const _VehiculoPageContent();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          const VehiculoCabecera(),
          Expanded(
            child: SafeArea(
              top: false,
              child: RefreshIndicator(
                onRefresh: () async =>
                    context.read<VehiculoAsignadoBloc>().add(const RefreshVehiculoAsignado()),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: const <Widget>[
                    _VehiculoEstado(),
                    SizedBox(height: 16),
                    VehiculoAccesos(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de matrícula + vencimientos, o el mensaje del estado sin datos
class _VehiculoEstado extends StatelessWidget {
  const _VehiculoEstado();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VehiculoAsignadoBloc, VehiculoAsignadoState>(
      builder: (BuildContext context, VehiculoAsignadoState state) => switch (state) {
        VehiculoAsignadoLoaded(:final VehiculoEntity vehiculo, :final TurnoEntity turno) => Column(
            children: <Widget>[
              VehiculoPlacaCard(vehiculo: vehiculo, turno: turno),
              const SizedBox(height: 16),
              VehiculoVencimientos(vehiculo: vehiculo),
            ],
          ),
        VehiculoAsignadoEmpty() => const VehiculoMensajeCard(
            icono: Icons.no_transfer_rounded,
            titulo: 'Sin vehículo asignado',
            detalle: 'No tienes ningún vehículo asignado en tu turno de hoy.',
            color: AppColors.onSurfaceMuted,
          ),
        VehiculoAsignadoError(:final String message) => VehiculoMensajeCard(
            icono: Icons.error_outline_rounded,
            titulo: 'No se pudo cargar el vehículo',
            detalle: '$message\nDesliza hacia abajo para reintentar.',
            color: AppColors.error,
          ),
        _ => const VehiculoMensajeCard.cargando(),
      },
    );
  }
}
