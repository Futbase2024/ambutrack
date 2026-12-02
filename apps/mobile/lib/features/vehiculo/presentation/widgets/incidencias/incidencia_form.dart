import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../auth/presentation/bloc/auth_state.dart';
import '../../bloc/incidencias/incidencias_bloc.dart';
import '../../bloc/incidencias/incidencias_event.dart';
import '../../bloc/incidencias/incidencias_state.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_bloc.dart';
import '../../bloc/vehiculo_asignado/vehiculo_asignado_state.dart';
import 'incidencia_campos_texto.dart';
import 'incidencia_form_fields.dart';

/// Formulario para reportar una incidencia del vehículo asignado.
class IncidenciaForm extends StatefulWidget {
  const IncidenciaForm({super.key, required this.matricula});

  final String matricula;

  @override
  State<IncidenciaForm> createState() => _IncidenciaFormState();
}

class _IncidenciaFormState extends State<IncidenciaForm> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _kilometrajeController = TextEditingController();

  TipoIncidencia? _tipoSeleccionado;
  PrioridadIncidencia _prioridadSeleccionada = PrioridadIncidencia.media;

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    _kilometrajeController.dispose();
    super.dispose();
  }

  Future<void> _reportarIncidencia() async {
    if (!_formKey.currentState!.validate()) return;

    if (_tipoSeleccionado == null) {
      _mostrarAviso('Revisa el formulario', 'Selecciona el tipo de incidencia');
      return;
    }
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) {
      _mostrarAviso('Error', 'No se pudo obtener información del usuario', esError: true);
      return;
    }
    final vehiculoState = context.read<VehiculoAsignadoBloc>().state;
    if (vehiculoState is! VehiculoAsignadoLoaded) {
      _mostrarAviso('Sin vehículo', 'No tienes un vehículo asignado para hoy', esError: true);
      return;
    }

    // Si es prioridad crítica, pedir confirmación
    if (_prioridadSeleccionada == PrioridadIncidencia.critica) {
      final bool? confirm = await _confirmarCritica();
      if (confirm != true) return;
    }

    // Validar kilometraje (obligatorio)
    final double? kilometraje = double.tryParse(_kilometrajeController.text.trim());
    if (kilometraje == null || kilometraje <= 0) {
      _mostrarAviso('Revisa el formulario', 'El kilometraje es obligatorio y debe ser mayor a 0');
      return;
    }

    if (!mounted) return;
    final incidencia = _construirIncidencia(authState, vehiculoState.vehiculo, kilometraje);
    context.read<IncidenciasBloc>().add(IncidenciasCreateRequested(incidencia));
  }

  IncidenciaVehiculoEntity _construirIncidencia(
    AuthAuthenticated authState,
    VehiculoEntity vehiculo,
    double kilometraje,
  ) {
    final String nombreReportante =
        authState.personal?.nombreCompleto ?? authState.user.nombreCompleto ?? authState.user.email;
    return IncidenciaVehiculoEntity(
      id: const Uuid().v4(),
      vehiculoId: vehiculo.id,
      reportadoPor: authState.user.id,
      reportadoPorNombre: nombreReportante.toUpperCase(),
      fechaReporte: DateTime.now(),
      tipo: _tipoSeleccionado!,
      prioridad: _prioridadSeleccionada,
      estado: EstadoIncidencia.reportada,
      titulo: _tituloController.text.trim(),
      descripcion: _descripcionController.text.trim(),
      kilometrajeReporte: kilometraje,
      empresaId: vehiculo.empresaId,
      createdAt: DateTime.now(),
    );
  }

  Future<bool?> _confirmarCritica() {
    return showProfessionalConfirmDialog(
      context,
      title: 'Incidencia Crítica',
      message: '¿Confirmas que esta incidencia es de prioridad CRÍTICA? '
          'El equipo de mantenimiento será notificado inmediatamente.',
      confirmLabel: 'Confirmar',
      cancelLabel: 'Cancelar',
      icon: Icons.warning_amber_rounded,
      iconColor: AppColors.error,
    );
  }

  void _mostrarAviso(String titulo, String mensaje, {bool esError = false}) {
    if (!mounted) return;
    showProfessionalResultDialog(
      context,
      title: titulo,
      message: mensaje,
      icon: esError ? Icons.error_outline : Icons.warning_amber_rounded,
      iconColor: esError ? AppColors.error : AppColors.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<IncidenciasBloc, IncidenciasState>(
      builder: (context, incidenciasState) {
        final bool isLoading = incidenciasState is IncidenciasLoading;
        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            children: [
              VehiculoAsignadoCard(matricula: widget.matricula),
              const SizedBox(height: AppSizes.spacingMedium),
              const IncidenciaFieldLabel('Tipo de Incidencia', required: true),
              TipoIncidenciaDropdown(
                seleccionado: _tipoSeleccionado,
                onChanged: isLoading ? null : (value) => setState(() => _tipoSeleccionado = value),
              ),
              const SizedBox(height: AppSizes.spacingMedium),
              const IncidenciaFieldLabel('Prioridad', required: true),
              PrioridadSelector(
                seleccionada: _prioridadSeleccionada,
                onChanged: (value) => setState(() => _prioridadSeleccionada = value),
                enabled: !isLoading,
              ),
              const SizedBox(height: AppSizes.spacingMedium),
              IncidenciaCamposTexto(
                tituloController: _tituloController,
                descripcionController: _descripcionController,
                kilometrajeController: _kilometrajeController,
                enabled: !isLoading,
              ),
              const SizedBox(height: AppSizes.spacingXLarge),
              IncidenciaBotonReportar(isLoading: isLoading, onPressed: _reportarIncidencia),
            ],
          ),
        );
      },
    );
  }
}
