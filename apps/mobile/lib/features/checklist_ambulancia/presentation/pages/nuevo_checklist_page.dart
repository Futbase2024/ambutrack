import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/checklist_bloc.dart';
import '../bloc/checklist_event.dart';
import '../bloc/checklist_state.dart';
import '../widgets/cargando_mensaje_view.dart';
import '../widgets/nuevo/checklist_formulario.dart';

/// Página para crear un nuevo checklist
///
/// Permite al usuario:
/// 1. Seleccionar tipo de checklist
/// 2. Verificar todos los items
/// 3. Ingresar kilometraje
/// 4. Guardar el checklist
class NuevoChecklistPage extends StatefulWidget {
  const NuevoChecklistPage({
    super.key,
    required this.vehiculoId,
  });

  /// ID del vehículo para el que se crea el checklist
  final String vehiculoId;

  @override
  State<NuevoChecklistPage> createState() => _NuevoChecklistPageState();
}

class _NuevoChecklistPageState extends State<NuevoChecklistPage> {
  TipoChecklist _tipoSeleccionado = TipoChecklist.preServicio;
  final _kilometrajeController = TextEditingController();
  final _observacionesController = TextEditingController();
  bool _cargandoPlantilla = false;

  @override
  void initState() {
    super.initState();
    _cargarPlantilla();
  }

  @override
  void dispose() {
    _kilometrajeController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  /// Carga la plantilla de items para el tipo seleccionado
  void _cargarPlantilla() {
    setState(() => _cargandoPlantilla = true);
    context.read<ChecklistBloc>().add(
          ChecklistEvent.iniciarNuevoChecklist(vehiculoId: widget.vehiculoId, tipo: _tipoSeleccionado),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: AppBar(
        title: const Text('Nuevo Checklist'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _mostrarDialogoCancelar,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Cancelar'),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<ChecklistBloc, ChecklistState>(
          listener: _onEstado,
          // El error solo se muestra en diálogo; el BLoC vuelve al borrador
          buildWhen: (_, ChecklistState c) => c.maybeWhen(error: (_, _) => false, orElse: () => true),
          builder: (context, state) {
            return state.maybeWhen(
              loading: () => const AppListSkeleton(),
              creandoChecklist: (vehiculoId, tipo, items, resultados, observaciones) => ChecklistFormulario(
                items: items,
                resultados: resultados,
                observaciones: observaciones,
                tipoSeleccionado: _tipoSeleccionado,
                onTipoChanged: (tipo) {
                  setState(() => _tipoSeleccionado = tipo);
                  _cargarPlantilla();
                },
                kilometrajeController: _kilometrajeController,
                observacionesController: _observacionesController,
              ),
              guardando: () => const CargandoMensajeView(mensaje: 'Guardando checklist...'),
              checklistGuardado: (checklist) => const ChecklistGuardadoView(),
              orElse: () => const Center(child: CircularProgressIndicator()),
            );
          },
        ),
      ),
      floatingActionButton: _GuardarChecklistFab(onGuardar: _guardarChecklist),
    );
  }

  void _onEstado(BuildContext context, ChecklistState state) {
    state.maybeWhen(
      creandoChecklist: (vehiculoId, tipo, items, resultados, obs) {
        if (_cargandoPlantilla) {
          setState(() => _cargandoPlantilla = false);
        }
      },
      error: (mensaje, vehiculoId) => _mostrarAviso(titulo: 'Error', mensaje: mensaje),
      checklistGuardado: (checklist) {
        debugPrint('✅ [NuevoChecklist] Checklist guardado, recargando historial y cerrando...');
        // Usar addPostFrameCallback para asegurar que todo se ejecute correctamente
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            debugPrint('🔙 [NuevoChecklist] Ejecutando Navigator.pop()');
            // Cerrar la página y retornar true para indicar éxito
            Navigator.of(context).pop(true);
          }
        });
      },
      orElse: () {},
    );
  }

  /// Diálogo profesional de error / aviso
  Future<void> _mostrarAviso({required String titulo, required String mensaje, bool esAviso = false}) {
    return showProfessionalResultDialog(
      context,
      title: titulo,
      message: mensaje,
      icon: esAviso ? Icons.warning_amber_rounded : Icons.error_outline,
      iconColor: esAviso ? AppColors.warning : AppColors.error,
    );
  }

  /// Muestra diálogo de confirmación para cancelar
  Future<void> _mostrarDialogoCancelar() async {
    final bool? cancelar = await showProfessionalConfirmDialog(
      context,
      title: '¿Cancelar checklist?',
      message: 'Se perderán todos los datos no guardados.',
      confirmLabel: 'Cancelar',
      cancelLabel: 'Continuar editando',
      icon: Icons.warning_amber_rounded,
      iconColor: AppColors.error,
    );

    if (cancelar == true && mounted) {
      context.read<ChecklistBloc>().add(const ChecklistEvent.cancelarChecklist());
      Navigator.of(context).pop();
    }
  }

  /// Valida el kilometraje introducido; muestra aviso y devuelve null si no es válido
  double? _validarKilometraje() {
    final String kilometrajeText = _kilometrajeController.text.trim();
    if (kilometrajeText.isEmpty) {
      _mostrarAviso(titulo: 'Kilometraje obligatorio', mensaje: 'Debes ingresar el kilometraje', esAviso: true);
      return null;
    }

    final double? kilometraje = double.tryParse(kilometrajeText);
    if (kilometraje == null || kilometraje <= 0) {
      _mostrarAviso(titulo: 'Kilometraje inválido', mensaje: 'Introduce un kilometraje mayor que 0', esAviso: true);
      return null;
    }
    return kilometraje;
  }

  /// Valida la sesión y los datos del personal; muestra aviso y devuelve null si faltan
  ({String empresaId, String realizadoPor, String nombre})? _datosUsuario() {
    final AuthState authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated || authState.personal == null) {
      debugPrint('❌ Error: Usuario no autenticado o sin datos de personal');
      _mostrarAviso(titulo: 'Sesión no válida', mensaje: 'Usuario no autenticado. Vuelve a iniciar sesión.');
      return null;
    }

    final personal = authState.personal!;
    final String? empresaId = personal.empresaId;
    final String? realizadoPor = personal.usuarioId;
    debugPrint('📋 [NuevoChecklist] Personal: ${personal.id} - usuario: $realizadoPor - empresa: $empresaId');

    if (empresaId == null || empresaId.isEmpty) {
      debugPrint('❌ Error: empresaId es null o vacío');
      _mostrarAviso(
        titulo: 'Sin empresa asignada',
        mensaje: 'Tu usuario no tiene empresa asignada. Contacta con el administrador para que te asigne una '
            'empresa.\n\nUsuario: ${personal.nombreCompleto} (${personal.dni ?? "sin DNI"})',
      );
      return null;
    }
    if (realizadoPor == null || realizadoPor.isEmpty) {
      debugPrint('❌ Error: usuarioId es null o vacío');
      _mostrarAviso(titulo: 'Usuario sin ID', mensaje: 'Usuario sin ID asignado. Contacta con el administrador.');
      return null;
    }
    return (empresaId: empresaId, realizadoPor: realizadoPor, nombre: personal.nombreCompleto.toUpperCase());
  }

  /// Guarda el checklist
  void _guardarChecklist() {
    final double? kilometraje = _validarKilometraje();
    if (kilometraje == null) return;

    final datos = _datosUsuario();
    if (datos == null) return;

    final String observaciones = _observacionesController.text.trim();
    context.read<ChecklistBloc>().add(
          ChecklistEvent.guardarChecklist(
            kilometraje: kilometraje,
            empresaId: datos.empresaId,
            realizadoPor: datos.realizadoPor,
            realizadoPorNombre: datos.nombre,
            observacionesGenerales: observaciones.isEmpty ? null : observaciones,
          ),
        );
  }
}

/// Botón flotante "Guardar Checklist" (activo solo con todos los items verificados)
class _GuardarChecklistFab extends StatelessWidget {
  const _GuardarChecklistFab({required this.onGuardar});

  final VoidCallback onGuardar;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChecklistBloc, ChecklistState>(
      builder: (context, state) {
        return state.maybeWhen(
          creandoChecklist: (vehiculoId, tipo, items, resultados, obs) {
            final bool todosVerificados = resultados.length == items.length;
            return FloatingActionButton.extended(
              onPressed: todosVerificados ? onGuardar : null,
              backgroundColor: todosVerificados ? AppColors.success : AppColors.gray400,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.save),
              label: const Text('Guardar Checklist'),
            );
          },
          orElse: () => const SizedBox.shrink(),
        );
      },
    );
  }
}
