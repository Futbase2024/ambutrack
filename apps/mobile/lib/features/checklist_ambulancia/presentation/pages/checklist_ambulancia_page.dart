import '../../../../core/widgets/offline/con_banner_pendientes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/checklist_bloc.dart';
import '../bloc/checklist_event.dart';
import '../cubit/vehiculo_asignado_cubit.dart';
import '../widgets/cargando_mensaje_view.dart';
import '../widgets/checklist_historial_body.dart';
import '../widgets/seleccion_vehiculo_flow.dart';
import '../widgets/sin_vehiculo_asignado_view.dart';

/// Página de Checklist de Ambulancia
///
/// Muestra el historial de checklists realizados
/// y permite crear nuevos checklists
class ChecklistAmbulanciaPage extends StatelessWidget {
  const ChecklistAmbulanciaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ChecklistBloc>(create: (_) => ChecklistBloc(repository: getIt())),
        BlocProvider<VehiculoAsignadoCubit>(create: (_) => VehiculoAsignadoCubit(repository: getIt())),
      ],
      child: const _ChecklistAmbulanciaPageContent(),
    );
  }
}

class _ChecklistAmbulanciaPageContent extends StatefulWidget {
  const _ChecklistAmbulanciaPageContent();

  @override
  State<_ChecklistAmbulanciaPageContent> createState() => _ChecklistAmbulanciaPageContentState();
}

class _ChecklistAmbulanciaPageContentState extends State<_ChecklistAmbulanciaPageContent> {
  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  /// Vehículo actual (asignado o elegido manualmente)
  String? get _vehiculoId {
    final VehiculoAsignadoState state = context.read<VehiculoAsignadoCubit>().state;
    return state is VehiculoAsignadoResuelto ? state.vehiculoId : null;
  }

  /// Resuelve el vehículo asignado y carga su historial
  Future<void> _cargarDatos() async {
    final AuthState authState = context.read<AuthBloc>().state;
    final String? personalId = authState is AuthAuthenticated ? authState.personal?.id : null;

    await context.read<VehiculoAsignadoCubit>().buscar(personalId);

    final String? vehiculoId = mounted ? _vehiculoId : null;
    if (vehiculoId != null) {
      _cargarHistorial(vehiculoId);
    }
  }

  void _cargarHistorial(String vehiculoId) {
    context.read<ChecklistBloc>().add(ChecklistEvent.cargarHistorial(vehiculoId: vehiculoId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VehiculoAsignadoCubit, VehiculoAsignadoState>(
      builder: (context, state) {
        final String? vehiculoId = state is VehiculoAsignadoResuelto ? state.vehiculoId : null;
        return Scaffold(
          backgroundColor: AppColors.gray50,
          appBar: AppBar(
            title: const Text('Checklist de Ambulancia'),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          body: SafeArea(
            child: ConBannerPendientes(
              child: switch (state) {
                VehiculoAsignadoBuscando() => const CargandoMensajeView(),
                VehiculoAsignadoResuelto(vehiculoId: null) => SinVehiculoAsignadoView(
                  mostrarBotonSeleccion: true,
                  onSeleccionarManual: _seleccionarVehiculo,
                ),
                VehiculoAsignadoResuelto() => ChecklistHistorialBody(
                  onCrearChecklist: _navegarANuevoChecklist,
                  onAbrirDetalle: _navegarADetalle,
                ),
              },
            ),
          ),
          floatingActionButton: vehiculoId != null
              ? FloatingActionButton.extended(
                  onPressed: _navegarANuevoChecklist,
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add),
                  label: const Text('Nuevo Checklist'),
                )
              : null,
        );
      },
    );
  }

  /// Selección manual de vehículo cuando no hay uno asignado
  Future<void> _seleccionarVehiculo() {
    return mostrarSeleccionVehiculoManual(
      context,
      onSeleccionado: (vehiculo) {
        context.read<VehiculoAsignadoCubit>().seleccionarManual(vehiculo.id);
        _cargarHistorial(vehiculo.id);
        debugPrint('✅ Vehículo seleccionado manualmente: ${vehiculo.matricula}');
      },
    );
  }

  /// Navega a la página de nuevo checklist
  Future<void> _navegarANuevoChecklist() async {
    final String? vehiculoId = _vehiculoId;
    if (vehiculoId == null) {
      await showProfessionalResultDialog(
        context,
        title: 'Sin vehículo asignado',
        message: 'No tienes un vehículo asignado.',
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
      return;
    }

    // Navegar y esperar el resultado
    final bool? result = await context.push<bool>('/checklist-ambulancia/nuevo?vehiculoId=$vehiculoId');

    // Si el resultado es true, significa que se guardó el checklist exitosamente
    if (result == true && mounted) {
      debugPrint('✅ [ChecklistAmbulancia] Checklist guardado, recargando historial...');
      _cargarHistorial(vehiculoId);

      await showProfessionalResultDialog(
        context,
        title: 'Checklist Guardado',
        message: 'El checklist se ha guardado correctamente.',
        icon: Icons.check_circle_outline,
        iconColor: AppColors.success,
      );
    }
  }

  /// Navega a la página de detalle de checklist
  Future<void> _navegarADetalle(String checklistId) async {
    await context.push('/checklist-ambulancia/$checklistId');

    // Al volver, recargar el historial para asegurar que el estado es correcto
    final String? vehiculoId = mounted ? _vehiculoId : null;
    if (vehiculoId != null) {
      debugPrint('🔄 [ChecklistAmbulancia] Volviendo de detalle, recargando historial...');
      _cargarHistorial(vehiculoId);
    }
  }
}
