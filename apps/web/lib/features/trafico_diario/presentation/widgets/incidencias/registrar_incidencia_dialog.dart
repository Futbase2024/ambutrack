import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_dropdown.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/cubit/incidencias_servicio_cubit.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/gestionar_incidencia_partes.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Resultado del registro: id de la incidencia y si se quiere gestionar ya
typedef IncidenciaRegistrada = ({String id, bool gestionarAhora});

/// Coordinación registra una incidencia en un traslado (p. ej. aviso telefónico).
/// Con [incidencia] edita el motivo/nota de una pendiente (se guarda la versión anterior).
Future<IncidenciaRegistrada?> showRegistrarIncidenciaDialog({
  required BuildContext context,
  required String trasladoId,
  required IncidenciasServicioCubit cubit,
  IncidenciaTrasladoEntity? incidencia,
}) {
  return showDialog<IncidenciaRegistrada>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _RegistrarIncidenciaDialog(trasladoId: trasladoId, cubit: cubit, incidencia: incidencia),
  );
}

class _RegistrarIncidenciaDialog extends StatefulWidget {
  const _RegistrarIncidenciaDialog({required this.trasladoId, required this.cubit, this.incidencia});

  final String trasladoId;
  final IncidenciasServicioCubit cubit;
  final IncidenciaTrasladoEntity? incidencia;

  @override
  State<_RegistrarIncidenciaDialog> createState() => _RegistrarIncidenciaDialogState();
}

class _RegistrarIncidenciaDialogState extends State<_RegistrarIncidenciaDialog> {
  late final TextEditingController _nota = TextEditingController(text: widget.incidencia?.notaConductor);
  late final Future<List<MotivoIncidenciaTrasladoEntity>> _motivos = _cargarMotivos();
  MotivoIncidenciaTrasladoEntity? _motivo;
  bool _gestionarAhora = true;
  bool _guardando = false;

  bool get _editando => widget.incidencia != null;

  bool get _valido {
    final MotivoIncidenciaTrasladoEntity? m = _motivo;
    return m != null && (!m.requiereNota || _nota.text.trim().isNotEmpty);
  }

  Future<List<MotivoIncidenciaTrasladoEntity>> _cargarMotivos() async {
    final List<MotivoIncidenciaTrasladoEntity> todos = await widget.cubit.repository.getMotivos();
    final List<MotivoIncidenciaTrasladoEntity> activos =
        todos.where((MotivoIncidenciaTrasladoEntity m) => m.activo).toList();
    final String? actual = widget.incidencia?.motivoId;
    _motivo ??= activos.where((MotivoIncidenciaTrasladoEntity m) => m.id == actual).firstOrNull;
    return activos;
  }

  @override
  void initState() {
    super.initState();
    _nota.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final NavigatorState navigator = Navigator.of(context);
    final String nota = _nota.text.trim();
    setState(() => _guardando = true);
    try {
      final IncidenciaTrasladoEntity? editada = widget.incidencia;
      if (editada != null) {
        await widget.cubit.editar(incidencia: editada, motivoId: _motivo!.id, nota: nota.isEmpty ? null : nota);
        navigator.pop((id: editada.id, gestionarAhora: false));
        return;
      }
      final String id = await widget.cubit.registrar(
        id: const Uuid().v4(),
        trasladoId: widget.trasladoId,
        motivoId: _motivo!.id,
        nota: nota.isEmpty ? null : nota,
      );
      navigator.pop((id: id, gestionarAhora: _gestionarAhora));
    } catch (e) {
      debugPrint('❌ RegistrarIncidenciaDialog: $e');
      if (!mounted) {
        return;
      }
      setState(() => _guardando = false);
      await showResultDialog(
        context: context,
        title: _editando ? 'No se pudo actualizar' : 'No se pudo registrar',
        message: e is PostgrestException ? e.message : 'Error inesperado. Inténtalo de nuevo.',
        type: ResultType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingXl),
            child: FutureBuilder<List<MotivoIncidenciaTrasladoEntity>>(
              future: _motivos,
              builder: (BuildContext context, AsyncSnapshot<List<MotivoIncidenciaTrasladoEntity>> snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSizes.spacing),
                    child: Center(child: AppLoadingIndicator(size: 64)),
                  );
                }
                return _Formulario(
                  motivos: snap.data ?? <MotivoIncidenciaTrasladoEntity>[],
                  editando: _editando,
                  motivo: _motivo,
                  nota: _nota,
                  gestionarAhora: _gestionarAhora,
                  guardando: _guardando,
                  onMotivo: (MotivoIncidenciaTrasladoEntity? m) => setState(() => _motivo = m),
                  onGestionarAhora: (bool v) => setState(() => _gestionarAhora = v),
                  onCancelar: () => Navigator.of(context).pop(),
                  onGuardar: _valido && !_guardando ? _guardar : null,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Campos del formulario (motivo predefinido, nota y "gestionar ahora")
class _Formulario extends StatelessWidget {
  const _Formulario({
    required this.motivos,
    required this.editando,
    required this.motivo,
    required this.nota,
    required this.gestionarAhora,
    required this.guardando,
    required this.onMotivo,
    required this.onGestionarAhora,
    required this.onCancelar,
    required this.onGuardar,
  });

  final List<MotivoIncidenciaTrasladoEntity> motivos;
  final bool editando;
  final MotivoIncidenciaTrasladoEntity? motivo;
  final TextEditingController nota;
  final bool gestionarAhora;
  final bool guardando;
  final ValueChanged<MotivoIncidenciaTrasladoEntity?> onMotivo;
  final ValueChanged<bool> onGestionarAhora;
  final VoidCallback onCancelar;
  final VoidCallback? onGuardar;

  @override
  Widget build(BuildContext context) {
    final bool notaObligatoria = motivo?.requiereNota ?? false;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          editando ? 'Editar incidencia' : 'Registrar incidencia',
          style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.gray900),
        ),
        const SizedBox(height: 4),
        Text(
          editando
              ? 'Corrige el motivo o la nota. El texto anterior queda guardado en el historial.'
              : 'Para avisos que llegan a coordinación (hospital, familia, paciente...). '
                  'Quedará registrada a tu nombre en el historial del traslado.',
          style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray600, height: 1.4),
        ),
        const SizedBox(height: AppSizes.spacing),
        AppDropdown<MotivoIncidenciaTrasladoEntity>(
          value: motivo,
          label: 'Motivo',
          hint: 'Selecciona el motivo',
          prefixIcon: Icons.report_problem_outlined,
          items: motivos
              .map(
                (MotivoIncidenciaTrasladoEntity m) =>
                    AppDropdownItem<MotivoIncidenciaTrasladoEntity>(value: m, label: m.mensaje),
              )
              .toList(),
          onChanged: guardando ? null : onMotivo,
        ),
        const SizedBox(height: AppSizes.spacing),
        TextField(
          controller: nota,
          enabled: !guardando,
          minLines: 2,
          maxLines: 4,
          maxLength: 1000,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(
            labelText: notaObligatoria ? 'Nota (obligatoria para este motivo)' : 'Nota (opcional)',
            hintText: 'Ej.: llamada de la planta 3 del hospital a las 18:50',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
          ),
        ),
        if (!editando)
          CheckboxListTile(
            value: gestionarAhora,
            onChanged: guardando ? null : (bool? v) => onGestionarAhora(v ?? false),
            title: const Text('Decidir ahora qué hacer con el servicio'),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
        const SizedBox(height: AppSizes.spacingSmall),
        GestionarIncidenciaBotones(
          guardando: guardando,
          onCancelar: onCancelar,
          onConfirmar: onGuardar,
          textoConfirmar: editando ? 'Actualizar' : 'Guardar',
          iconoConfirmar: editando ? Icons.save : Icons.add,
        ),
      ],
    );
  }
}
