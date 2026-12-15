import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/jt_incidencias_cubit.dart';

/// Hoja "Decisión de coordinación" de una incidencia. Devuelve la decisión o null
Future<JtDecision?> pedirDecision(BuildContext context, {required IncidenciaTrasladoEntity incidencia}) {
  return showModalBottomSheet<JtDecision>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    isDismissible: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _DecisionSheet(incidencia: incidencia),
  );
}

class _DecisionSheet extends StatefulWidget {
  const _DecisionSheet({required this.incidencia});

  final IncidenciaTrasladoEntity incidencia;

  @override
  State<_DecisionSheet> createState() => _DecisionSheetState();
}

class _DecisionSheetState extends State<_DecisionSheet> {
  final TextEditingController _mensaje = TextEditingController();
  ResolucionIncidenciaTraslado? _resolucion;
  TimeOfDay? _hora;
  bool _vuelta = false;

  @override
  void dispose() {
    _mensaje.dispose();
    super.dispose();
  }

  bool get _valida {
    final ResolucionIncidenciaTraslado? r = _resolucion;
    if (r == null) {
      return false;
    }
    if (r == ResolucionIncidenciaTraslado.esperar) {
      return _mensaje.text.trim().isNotEmpty;
    }
    return r != ResolucionIncidenciaTraslado.reprogramado || _hora != null;
  }

  bool get _admiteVuelta => (_resolucion?.admiteVuelta ?? false) && (widget.incidencia.traslado?.esIda ?? false);

  Future<void> _elegirHora() async {
    final TimeOfDay? h = await showTimePicker(context: context, initialTime: _hora ?? TimeOfDay.now());
    if (h != null && mounted) {
      setState(() => _hora = h);
    }
  }

  void _confirmar() {
    final TimeOfDay? h = _hora;
    final String texto = _mensaje.text.trim();
    Navigator.of(context).pop(
      JtDecision(
        resolucion: _resolucion!,
        mensaje: texto.isEmpty ? null : texto,
        incluirVuelta: _admiteVuelta && _vuelta,
        nuevaHora: _resolucion == ResolucionIncidenciaTraslado.reprogramado && h != null
            ? '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}'
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Titulo(mensaje: widget.incidencia.mensaje),
              const SizedBox(height: 8),
              for (final ResolucionIncidenciaTraslado r in ResolucionIncidenciaTraslado.deCoordinacion)
                _Opcion(resolucion: r, seleccionada: r == _resolucion, onTap: () => setState(() => _resolucion = r)),
              _Extras(
                resolucion: _resolucion,
                hora: _hora,
                admiteVuelta: _admiteVuelta,
                vuelta: _vuelta,
                mensaje: _mensaje,
                onHora: _elegirHora,
                onVuelta: (bool v) => setState(() => _vuelta = v),
                onMensaje: () => setState(() {}),
              ),
              const SizedBox(height: 16),
              _BotonEnviar(onPressed: _valida ? _confirmar : null),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hora (reprogramar), vuelta y mensaje al conductor
class _Extras extends StatelessWidget {
  const _Extras({
    required this.resolucion,
    required this.hora,
    required this.admiteVuelta,
    required this.vuelta,
    required this.mensaje,
    required this.onHora,
    required this.onVuelta,
    required this.onMensaje,
  });

  final ResolucionIncidenciaTraslado? resolucion;
  final TimeOfDay? hora;
  final bool admiteVuelta;
  final bool vuelta;
  final TextEditingController mensaje;
  final VoidCallback onHora;
  final ValueChanged<bool> onVuelta;
  final VoidCallback onMensaje;

  @override
  Widget build(BuildContext context) {
    final bool esperar = resolucion == ResolucionIncidenciaTraslado.esperar;
    final TimeOfDay? h = hora;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (resolucion == ResolucionIncidenciaTraslado.reprogramado) ...<Widget>[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onHora,
            icon: const Icon(Icons.schedule_rounded),
            label: Text(h == null ? 'Elegir nueva hora' : 'Nueva hora: ${h.format(context)}'),
          ),
        ],
        if (admiteVuelta)
          SwitchListTile(
            value: vuelta,
            onChanged: onVuelta,
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppColors.primary,
            title: const Text('Aplicar también a la vuelta'),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: mensaje,
          onChanged: (_) => onMensaje(),
          maxLines: 3,
          minLines: 2,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(
            labelText: esperar ? 'Mensaje al conductor (obligatorio)' : 'Mensaje al conductor (opcional)',
            hintText: esperar ? 'Ej.: espera 10 minutos más' : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}

class _BotonEnviar extends StatelessWidget {
  const _BotonEnviar({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.send_rounded),
      label: const Text('Enviar decisión'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Decisión de coordinación', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
              Text(mensaje, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded),
          color: AppColors.onSurfaceMuted,
          tooltip: 'Cerrar',
        ),
      ],
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({required this.resolucion, required this.seleccionada, required this.onTap});

  final ResolucionIncidenciaTraslado resolucion;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      tileColor: seleccionada ? AppColors.primarySoft : null,
      leading: Icon(
        seleccionada ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
        color: seleccionada ? AppColors.primary : AppColors.onSurfaceMuted,
      ),
      title: Text(resolucion.accion, style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
    );
  }
}
