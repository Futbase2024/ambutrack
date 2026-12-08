import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/checklist_bloc.dart';
import '../bloc/checklist_event.dart';
import '../bloc/checklist_state.dart';
import '../cubit/checklist_contexto_cubit.dart';
import '../widgets/cargando_mensaje_view.dart';
import '../widgets/nuevo/checklist_formulario.dart';
import '../widgets/nuevo/checklist_pie.dart';
import '../widgets/nuevo/nuevo_checklist_cabecera.dart';

/// Nuevo checklist del vehículo (rediseño Stitch)
///
/// Cabecera fija con matrícula, tipo, kilometraje y progreso; secciones
/// plegables por categoría (OK / Falta / Dañado / N/A) y dock "Enviar checklist"
/// activo solo con todos los elementos revisados.
class NuevoChecklistPage extends StatelessWidget {
  const NuevoChecklistPage({super.key, required this.vehiculoId});

  /// ID del vehículo para el que se crea el checklist
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ChecklistContextoCubit>(
      create: (_) => ChecklistContextoCubit(getIt())..cargar(vehiculoId),
      child: _NuevoChecklistView(vehiculoId: vehiculoId),
    );
  }
}

class _NuevoChecklistView extends StatefulWidget {
  const _NuevoChecklistView({required this.vehiculoId});

  final String vehiculoId;

  @override
  State<_NuevoChecklistView> createState() => _NuevoChecklistViewState();
}

class _NuevoChecklistViewState extends State<_NuevoChecklistView> {
  TipoChecklist _tipo = TipoChecklist.preServicio;
  final TextEditingController _kilometraje = TextEditingController();
  final TextEditingController _observaciones = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarPlantilla();
  }

  @override
  void dispose() {
    _kilometraje.dispose();
    _observaciones.dispose();
    super.dispose();
  }

  void _cargarPlantilla() {
    context.read<ChecklistBloc>().add(ChecklistEvent.iniciarNuevoChecklist(vehiculoId: widget.vehiculoId, tipo: _tipo));
  }

  @override
  Widget build(BuildContext context) {
    final ChecklistState state = context.watch<ChecklistBloc>().state;
    final ChecklistContexto contexto = context.watch<ChecklistContextoCubit>().state;
    final ({int revisados, int total})? progreso = state.maybeWhen(
      creandoChecklist: (_, _, List<ItemChecklistEntity> items, Map<int, ResultadoItem> res, _) =>
          (revisados: res.length, total: items.length),
      orElse: () => null,
    );

    return PopScope(
      canPop: (progreso?.revisados ?? 0) == 0,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) _confirmarSalir();
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            NuevoChecklistCabecera(
              onVolver: () => Navigator.of(context).maybePop(),
              matricula: contexto.matricula,
              tipo: _tipo,
              onTipo: progreso == null ? null : _cambiarTipo,
              kmController: _kilometraje,
              kmAnterior: contexto.kmActual,
              revisados: progreso?.revisados ?? 0,
              total: progreso?.total ?? 0,
            ),
            Expanded(
              child: BlocListener<ChecklistBloc, ChecklistState>(
                listener: _onEstado,
                child: _Cuerpo(state: state, observacionesController: _observaciones),
              ),
            ),
            if (progreso != null)
              ChecklistDockEnviar(
                completo: progreso.total > 0 && progreso.revisados == progreso.total,
                onEnviar: _guardarChecklist,
              ),
          ],
        ),
      ),
    );
  }

  /// Cambiar de tipo recarga la plantilla: si ya hay elementos revisados, se confirma
  Future<void> _cambiarTipo(TipoChecklist tipo) async {
    final bool hayProgreso = context.read<ChecklistBloc>().state.maybeWhen(
          creandoChecklist: (_, _, _, Map<int, ResultadoItem> res, _) => res.isNotEmpty,
          orElse: () => false,
        );
    if (hayProgreso) {
      final bool? seguir = await showProfessionalConfirmDialog(
        context,
        title: '¿Cambiar de tipo?',
        message: 'Se perderán los elementos que ya has revisado en este checklist.',
        confirmLabel: 'Cambiar',
        cancelLabel: 'Seguir aquí',
        icon: Icons.swap_horiz,
        iconColor: AppColors.warning,
      );
      if (seguir != true || !mounted) return;
    }
    setState(() => _tipo = tipo);
    _cargarPlantilla();
  }

  void _onEstado(BuildContext context, ChecklistState state) {
    state.maybeWhen(
      error: (String mensaje, _) => _aviso(titulo: 'No se pudo enviar', mensaje: mensaje),
      checklistGuardado: (_) {
        debugPrint('✅ [NuevoChecklist] Checklist guardado, cerrando...');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) Navigator.of(context).pop(true);
        });
      },
      orElse: () {},
    );
  }

  Future<void> _aviso({required String titulo, required String mensaje, bool esAviso = false}) {
    return showProfessionalResultDialog(
      context,
      title: titulo,
      message: mensaje,
      icon: esAviso ? Icons.warning_amber_rounded : Icons.error_outline,
      iconColor: esAviso ? AppColors.warning : AppColors.error,
    );
  }

  Future<void> _confirmarSalir() async {
    final bool? salir = await showProfessionalConfirmDialog(
      context,
      title: '¿Salir sin enviar?',
      message: 'Se perderán los elementos que ya has revisado.',
      confirmLabel: 'Salir',
      cancelLabel: 'Seguir revisando',
      icon: Icons.warning_amber_rounded,
      iconColor: AppColors.error,
    );
    if (salir == true && mounted) {
      context.read<ChecklistBloc>().add(const ChecklistEvent.cancelarChecklist());
      Navigator.of(context).pop();
    }
  }

  /// Kilometraje obligatorio y mayor que 0; muestra aviso y devuelve null si no es válido
  double? _validarKilometraje() {
    final double? km = double.tryParse(_kilometraje.text.trim());
    if (km == null || km <= 0) {
      _aviso(titulo: 'Falta el kilometraje', mensaje: 'Introduce el kilometraje actual del vehículo.', esAviso: true);
      return null;
    }
    return km;
  }

  /// Valida la sesión y los datos del personal; muestra aviso y devuelve null si faltan
  ({String empresaId, String realizadoPor, String nombre})? _datosUsuario() {
    final AuthState authState = context.read<AuthBloc>().state;
    final TPersonalEntity? personal = authState is AuthAuthenticated ? authState.personal : null;
    final String? empresaId = personal?.empresaId;
    final String? realizadoPor = personal?.usuarioId;
    if (personal == null || empresaId == null || empresaId.isEmpty || realizadoPor == null || realizadoPor.isEmpty) {
      debugPrint('❌ [NuevoChecklist] Sesión o personal incompletos (empresa: $empresaId, usuario: $realizadoPor)');
      _aviso(
        titulo: 'Sesión no válida',
        mensaje: 'Tu usuario no tiene empresa o identificador asignado. Vuelve a iniciar sesión o contacta '
            'con el administrador.',
      );
      return null;
    }
    return (empresaId: empresaId, realizadoPor: realizadoPor, nombre: personal.nombreCompleto.toUpperCase());
  }

  void _guardarChecklist() {
    FocusManager.instance.primaryFocus?.unfocus();
    final double? kilometraje = _validarKilometraje();
    if (kilometraje == null) return;
    final datos = _datosUsuario();
    if (datos == null) return;

    final String observaciones = _observaciones.text.trim();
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

/// Contenido según el estado del BLoC (el error solo se muestra en diálogo)
class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.state, required this.observacionesController});

  final ChecklistState state;
  final TextEditingController observacionesController;

  @override
  Widget build(BuildContext context) {
    return state.maybeWhen(
      creandoChecklist: (_, TipoChecklist tipo, List<ItemChecklistEntity> items, Map<int, ResultadoItem> res,
              Map<int, String> obs) =>
          ChecklistFormulario(
        tipo: tipo,
        items: items,
        resultados: res,
        observaciones: obs,
        observacionesController: observacionesController,
      ),
      guardando: () => const SafeArea(top: false, child: CargandoMensajeView(mensaje: 'Enviando checklist...')),
      checklistGuardado: (_) => const SafeArea(top: false, child: ChecklistGuardadoView()),
      orElse: () => const SafeArea(top: false, child: AppListSkeleton()),
    );
  }
}
