import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/dialogs/dialogs.dart';
import '../../bloc/checklist/checklist_bloc.dart';
import '../../bloc/checklist/checklist_event.dart';
import '../../bloc/checklist/checklist_state.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_bloc.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_event.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_state.dart';
import '../../widgets/checklist/checklist_mensual_contenido.dart';

/// Página para realizar checklist mensual del vehículo (Protocolo A2)
class ChecklistMensualPage extends StatelessWidget {
  const ChecklistMensualPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => getIt<ChecklistBloc>()),
        BlocProvider(
          create: (context) => getIt<VehiculoAsignadoBloc>()..add(const LoadVehiculoAsignado()),
        ),
      ],
      child: const _ChecklistMensualView(),
    );
  }
}

class _ChecklistMensualView extends StatefulWidget {
  const _ChecklistMensualView();

  @override
  State<_ChecklistMensualView> createState() => _ChecklistMensualViewState();
}

class _ChecklistMensualViewState extends State<_ChecklistMensualView> {
  final _kilometrajeController = TextEditingController();
  final _observacionesController = TextEditingController();

  @override
  void dispose() {
    _kilometrajeController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: _ChecklistAppBar(onGuardar: () => _guardarChecklist(context)),
      body: SafeArea(
        child: BlocConsumer<ChecklistBloc, ChecklistState>(
          listener: _onEstadoChecklist,
          builder: (context, checklistState) => ChecklistMensualContenido(
            checklistState: checklistState,
            kilometrajeController: _kilometrajeController,
            observacionesController: _observacionesController,
          ),
        ),
      ),
    );
  }

  void _onEstadoChecklist(BuildContext context, ChecklistState state) {
    if (state is ChecklistSaved) {
      showProfessionalResultDialog(
        context,
        title: 'Checklist Guardado',
        message: 'El checklist mensual ha sido completado y guardado exitosamente.',
        icon: Icons.check_circle_outline,
        iconColor: AppColors.success,
        onClose: () => context.pop(), // Volver a la página anterior
      );
    } else if (state is ChecklistError) {
      showProfessionalResultDialog(
        context,
        title: 'Error en el checklist',
        message: state.message,
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
    }
  }

  void _guardarChecklist(BuildContext context) {
    final state = context.read<ChecklistBloc>().state;
    if (state is! ChecklistTemplateLoaded) return;

    final vehiculoState = context.read<VehiculoAsignadoBloc>().state;
    if (vehiculoState is! VehiculoAsignadoLoaded) return;

    final double? kilometraje = _validarKilometraje(context);
    if (kilometraje == null) return;

    // Verificar que al menos un item esté marcado como presente
    final bool hayVerificados = state.items.any((item) => item.resultado == ResultadoItem.presente);
    if (!hayVerificados) {
      _mostrarAviso(context, 'Por favor, verifica al menos un item');
      return;
    }

    final String observaciones = _observacionesController.text.trim();
    context.read<ChecklistBloc>().add(
          SaveChecklist(
            vehiculoId: vehiculoState.vehiculo.id,
            tipo: TipoChecklist.mensual,
            kilometraje: kilometraje,
            items: state.items,
            observacionesGenerales: observaciones.isEmpty ? null : observaciones,
          ),
        );
  }

  /// Devuelve el kilometraje válido o `null` (mostrando el aviso correspondiente).
  double? _validarKilometraje(BuildContext context) {
    final String texto = _kilometrajeController.text.trim();
    if (texto.isEmpty) {
      _mostrarAviso(context, 'Por favor, ingresa el kilometraje actual');
      return null;
    }
    final double? kilometraje = double.tryParse(texto);
    if (kilometraje == null || kilometraje <= 0) {
      _mostrarAviso(context, 'El kilometraje debe ser un número válido');
      return null;
    }
    return kilometraje;
  }

  void _mostrarAviso(BuildContext context, String mensaje) {
    showProfessionalResultDialog(
      context,
      title: 'Revisa el checklist',
      message: mensaje,
      icon: Icons.warning_amber_rounded,
      iconColor: AppColors.warning,
    );
  }
}

/// AppBar del checklist con el botón de guardar (solo con plantilla cargada).
class _ChecklistAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ChecklistAppBar({required this.onGuardar});

  final VoidCallback onGuardar;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: 'Volver',
        onPressed: () => context.pop(),
      ),
      title: const Text('Checklist Mensual', style: TextStyle(fontWeight: FontWeight.w600)),
      actions: [
        BlocBuilder<ChecklistBloc, ChecklistState>(
          builder: (context, state) {
            if (state is! ChecklistTemplateLoaded) return const SizedBox.shrink();
            return IconButton(
              icon: const Icon(Icons.save),
              tooltip: 'Guardar checklist',
              onPressed: onGuardar,
            );
          },
        ),
      ],
    );
  }
}
