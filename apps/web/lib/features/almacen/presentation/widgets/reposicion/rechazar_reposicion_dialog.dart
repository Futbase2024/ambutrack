import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_fields.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_layout.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_style.dart';
import 'package:flutter/material.dart';

/// Pide el motivo del rechazo. Devuelve null si se cancela
Future<String?> pedirMotivoRechazo(BuildContext context, SolicitudReposicionEntity solicitud) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _RechazarDialog(solicitud: solicitud),
  );
}

class _RechazarDialog extends StatefulWidget {
  const _RechazarDialog({required this.solicitud});

  final SolicitudReposicionEntity solicitud;

  @override
  State<_RechazarDialog> createState() => _RechazarDialogState();
}

class _RechazarDialogState extends State<_RechazarDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  void _guardar() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_motivo.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final SolicitudReposicionEntity s = widget.solicitud;
    return GestionFormDialog(
      title: 'Rechazar solicitud',
      subtitle: '${(s.productoNombre ?? 'Material').toUpperCase()} · ${s.matricula ?? ''}',
      icon: Icons.block,
      size: GestionFormSize.small,
      formKey: _formKey,
      destructive: true,
      saveLabel: 'Rechazar',
      onSave: _guardar,
      children: <Widget>[
        GestionFormRow(
          label: 'Motivo',
          required: true,
          multiline: true,
          child: GestionTextField(
            controller: _motivo,
            maxLines: 3,
            hint: 'El técnico recibirá este motivo',
            validator: GestionFormStyle.requerido,
          ),
        ),
      ],
    );
  }
}
