import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Formulario de un mensaje predefinido. Devuelve la entidad a guardar.
Future<MotivoIncidenciaTrasladoEntity?> showMotivoIncidenciaFormDialog({
  required BuildContext context,
  required int ordenPorDefecto,
  MotivoIncidenciaTrasladoEntity? motivo,
}) {
  return showDialog<MotivoIncidenciaTrasladoEntity>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _MotivoFormDialog(motivo: motivo, ordenPorDefecto: ordenPorDefecto),
  );
}

class _MotivoFormDialog extends StatefulWidget {
  const _MotivoFormDialog({required this.ordenPorDefecto, this.motivo});

  final MotivoIncidenciaTrasladoEntity? motivo;
  final int ordenPorDefecto;

  @override
  State<_MotivoFormDialog> createState() => _MotivoFormDialogState();
}

class _MotivoFormDialogState extends State<_MotivoFormDialog> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _mensaje = TextEditingController(text: widget.motivo?.mensaje);
  late final TextEditingController _orden =
      TextEditingController(text: '${widget.motivo?.orden ?? widget.ordenPorDefecto}');
  late bool _requiereNota = widget.motivo?.requiereNota ?? false;

  bool get _editando => widget.motivo != null;

  @override
  void dispose() {
    _mensaje.dispose();
    _orden.dispose();
    super.dispose();
  }

  /// Código estable a partir del mensaje ("No contesta nadie" → no_contesta_nadie)
  static String _codigo(String texto) {
    const String con = 'áéíóúüñ';
    const String sin = 'aeiouun';
    final StringBuffer b = StringBuffer();
    for (final String c in texto.toLowerCase().split('')) {
      final int i = con.indexOf(c);
      b.write(i >= 0 ? sin[i] : c);
    }
    final String limpio = b.toString().replaceAll(RegExp('[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
    final String corto = limpio.length > 40 ? limpio.substring(0, 40) : limpio;
    return '${corto}_${DateTime.now().millisecondsSinceEpoch % 100000}';
  }

  void _guardar() {
    if (!(_form.currentState?.validate() ?? false)) {
      return;
    }
    final String mensaje = _mensaje.text.trim();
    final MotivoIncidenciaTrasladoEntity? m = widget.motivo;
    Navigator.of(context).pop(MotivoIncidenciaTrasladoEntity(
      id: m?.id ?? '',
      codigo: m?.codigo ?? _codigo(mensaje),
      mensaje: mensaje,
      requiereNota: _requiereNota,
      orden: int.tryParse(_orden.text) ?? widget.ordenPorDefecto,
      activo: m?.activo ?? true,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      title: Text(
        _editando ? 'Editar mensaje' : 'Nuevo mensaje',
        style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppColors.gray900),
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                controller: _mensaje,
                autofocus: true,
                maxLength: 120,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Mensaje que verá coordinación'),
                validator: (String? v) => (v?.trim().isEmpty ?? true) ? 'Escribe el mensaje' : null,
              ),
              TextFormField(
                controller: _orden,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(labelText: 'Orden en la lista'),
              ),
              SwitchListTile(
                value: _requiereNota,
                onChanged: (bool v) => setState(() => _requiereNota = v),
                contentPadding: EdgeInsets.zero,
                title: const Text('Obligar al conductor a escribir una nota'),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        ElevatedButton.icon(
          onPressed: _guardar,
          icon: Icon(_editando ? Icons.save : Icons.add),
          label: Text(_editando ? 'Actualizar' : 'Guardar'),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
        ),
      ],
    );
  }
}
