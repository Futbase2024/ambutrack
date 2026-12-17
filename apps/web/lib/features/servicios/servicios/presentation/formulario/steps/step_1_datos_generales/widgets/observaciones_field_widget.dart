import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:flutter/material.dart';

/// Campo de texto del paso 1 (observaciones, referencias…).
///
/// Sincroniza el texto cuando [value] cambia desde fuera (p. ej. al volcar
/// el servicio en edición, que llega después del primer pintado).
class ObservacionesFieldWidget extends StatefulWidget {
  const ObservacionesFieldWidget({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.onChanged,
    this.maxLines = 1,
  });

  final String label;
  final String hint;
  final String? value;
  final ValueChanged<String?> onChanged;
  final int maxLines;

  @override
  State<ObservacionesFieldWidget> createState() => _ObservacionesFieldWidgetState();
}

class _ObservacionesFieldWidgetState extends State<ObservacionesFieldWidget> {
  late final TextEditingController _controller = TextEditingController(text: widget.value ?? '');

  @override
  void didUpdateWidget(covariant ObservacionesFieldWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final String nuevo = widget.value ?? '';
    if (nuevo != _controller.text) {
      _controller.value = TextEditingValue(
        text: nuevo,
        selection: TextSelection.collapsed(offset: nuevo.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool multilinea = widget.maxLines > 1;
    return GestionFormRow(
      label: widget.label,
      multiline: multilinea,
      child: TextFormField(
        controller: _controller,
        maxLines: widget.maxLines,
        minLines: multilinea ? widget.maxLines : null,
        keyboardType: multilinea ? TextInputType.multiline : null,
        textInputAction: multilinea ? TextInputAction.newline : TextInputAction.next,
        style: GestionFormStyle.text,
        decoration: GestionFormStyle.decoration(hint: widget.hint),
        onChanged: widget.onChanged,
      ),
    );
  }
}
