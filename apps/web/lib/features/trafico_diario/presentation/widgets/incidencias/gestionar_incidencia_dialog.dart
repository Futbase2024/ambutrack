import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/cubit/incidencias_servicio_cubit.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/gestionar_incidencia_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencia_servicio_formato.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Abre el diálogo de gestión de una incidencia
Future<void> showGestionarIncidenciaDialog({
  required BuildContext context,
  required IncidenciaTrasladoEntity incidencia,
  required IncidenciasServicioCubit cubit,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => GestionarIncidenciaDialog(incidencia: incidencia, cubit: cubit),
  );
}

/// Coordinación decide qué hacer con la incidencia y avisa al conductor
class GestionarIncidenciaDialog extends StatefulWidget {
  const GestionarIncidenciaDialog({required this.incidencia, required this.cubit, super.key});

  final IncidenciaTrasladoEntity incidencia;
  final IncidenciasServicioCubit cubit;

  @override
  State<GestionarIncidenciaDialog> createState() => _GestionarIncidenciaDialogState();
}

class _GestionarIncidenciaDialogState extends State<GestionarIncidenciaDialog> {
  final TextEditingController _mensaje = TextEditingController();
  ResolucionIncidenciaTraslado? _resolucion;
  TimeOfDay? _nuevaHora;
  bool _incluirVuelta = true;
  bool _guardando = false;

  /// Último texto puesto automáticamente: si el usuario no lo ha tocado se
  /// puede reemplazar al cambiar de opción; si lo ha editado, se respeta.
  String _sugerido = '';

  bool get _esIda => widget.incidencia.traslado?.esIda ?? false;

  bool get _valido {
    final ResolucionIncidenciaTraslado? r = _resolucion;
    if (r == null) {
      return false;
    }
    if (r == ResolucionIncidenciaTraslado.esperar && _mensaje.text.trim().isEmpty) {
      return false;
    }
    if (r == ResolucionIncidenciaTraslado.reprogramado && _nuevaHora == null) {
      return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    _mensaje.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _mensaje.dispose();
    super.dispose();
  }

  Future<void> _elegirHora() async {
    final TimeOfDay? h = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (h != null) {
      setState(() => _nuevaHora = h);
      _proponerMensaje();
    }
  }

  void _elegirOpcion(ResolucionIncidenciaTraslado r) {
    setState(() => _resolucion = r);
    _proponerMensaje();
  }

  /// Rellena el mensaje con el texto sugerido de la opción elegida
  void _proponerMensaje() {
    final ResolucionIncidenciaTraslado? r = _resolucion;
    final String actual = _mensaje.text.trim();
    if (r == null || (actual.isNotEmpty && actual != _sugerido)) {
      return;
    }
    final TimeOfDay? h = _nuevaHora;
    _sugerido = IncidenciaServicioFormato.mensajeSugerido(
      r,
      nuevaHora: h == null ? null : '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}',
    );
    _mensaje.value = TextEditingValue(
      text: _sugerido,
      selection: TextSelection.collapsed(offset: _sugerido.length),
    );
  }

  Future<void> _confirmar() async {
    final ResolucionIncidenciaTraslado r = _resolucion!;
    final NavigatorState navigator = Navigator.of(context);
    setState(() => _guardando = true);
    final TimeOfDay? h = _nuevaHora;
    try {
      await widget.cubit.resolver(
        incidencia: widget.incidencia,
        resolucion: r,
        mensaje: _mensaje.text.trim().isEmpty ? null : _mensaje.text.trim(),
        incluirVuelta: _esIda && r.admiteVuelta && _incluirVuelta,
        nuevaHora: h == null ? null : '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}:00',
      );
      if (!mounted) {
        return;
      }
      navigator.pop();
      await showResultDialog(
        context: navigator.context,
        title: 'Incidencia gestionada',
        message: '${r.accion}. El conductor ha recibido el aviso.',
        type: ResultType.success,
      );
    } catch (e) {
      debugPrint('❌ GestionarIncidenciaDialog: $e');
      if (!mounted) {
        return;
      }
      setState(() => _guardando = false);
      await showResultDialog(
        context: context,
        title: 'No se pudo gestionar',
        message: e is PostgrestException ? e.message : 'Error inesperado. Inténtalo de nuevo.',
        type: ResultType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ResolucionIncidenciaTraslado? r = _resolucion;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.paddingXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Gestionar incidencia',
                style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.gray900),
              ),
              const SizedBox(height: AppSizes.spacingMedium),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      GestionarIncidenciaResumen(incidencia: widget.incidencia),
                      const SizedBox(height: AppSizes.spacing),
                      GestionarIncidenciaOpciones(
                        seleccionada: r,
                        onChanged: _elegirOpcion,
                      ),
                      if (r == ResolucionIncidenciaTraslado.reprogramado)
                        GestionarIncidenciaHora(hora: _nuevaHora, onElegir: _elegirHora),
                      if (r != null && r.admiteVuelta && _esIda)
                        CheckboxListTile(
                          value: _incluirVuelta,
                          onChanged: (bool? v) => setState(() => _incluirVuelta = v ?? false),
                          title: const Text('Aplicar también a la VUELTA de este servicio (si existe)'),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                        ),
                      const SizedBox(height: AppSizes.spacingSmall),
                      TextField(
                        controller: _mensaje,
                        minLines: 2,
                        maxLines: 4,
                        maxLength: 500,
                        textInputAction: TextInputAction.newline,
                        decoration: InputDecoration(
                          labelText: r == ResolucionIncidenciaTraslado.esperar
                              ? 'Mensaje al conductor (obligatorio: cuánto debe esperar)'
                              : 'Mensaje al conductor (puedes editarlo)',
                          hintText: 'Elige una opción para proponer un mensaje',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.spacing),
              GestionarIncidenciaBotones(
                guardando: _guardando,
                onCancelar: () => Navigator.of(context).pop(),
                onConfirmar: _valido && !_guardando ? _confirmar : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
