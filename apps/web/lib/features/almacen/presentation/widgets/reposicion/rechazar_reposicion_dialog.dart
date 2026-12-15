import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_fields.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_layout.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_style.dart';
import 'package:material_ui/material_ui.dart';

/// Pide el motivo del rechazo. Devuelve null si se cancela
Future<String?> pedirMotivoRechazo(BuildContext context, SolicitudReposicionEntity solicitud) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _TextoSolicitudDialog(
      solicitud: solicitud,
      titulo: 'Rechazar solicitud',
      icono: Icons.block,
      etiqueta: 'Motivo',
      pista: 'El técnico recibirá este motivo',
      boton: 'Rechazar',
      destructivo: true,
    ),
  );
}

/// Pide cómo se ha atendido la solicitud sin pasar por el almacén. Devuelve null si se cancela
Future<String?> pedirNotaAtencion(BuildContext context, SolicitudReposicionEntity solicitud) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _TextoSolicitudDialog(
      solicitud: solicitud,
      titulo: 'Atender sin almacén',
      icono: Icons.task_alt,
      etiqueta: 'Cómo se ha atendido',
      pista: 'Ej.: botella cambiada por el proveedor de gases. No se mueve stock del almacén.',
      boton: 'Atender',
      destructivo: false,
    ),
  );
}

/// Diálogo con un texto obligatorio sobre una solicitud (motivo de rechazo o nota de atención)
class _TextoSolicitudDialog extends StatefulWidget {
  const _TextoSolicitudDialog({
    required this.solicitud,
    required this.titulo,
    required this.icono,
    required this.etiqueta,
    required this.pista,
    required this.boton,
    required this.destructivo,
  });

  final SolicitudReposicionEntity solicitud;
  final String titulo;
  final IconData icono;
  final String etiqueta;
  final String pista;
  final String boton;
  final bool destructivo;

  @override
  State<_TextoSolicitudDialog> createState() => _TextoSolicitudDialogState();
}

class _TextoSolicitudDialogState extends State<_TextoSolicitudDialog> {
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
      title: widget.titulo,
      subtitle: '${(s.productoNombre ?? 'Material').toUpperCase()} · ${s.matricula ?? ''}',
      icon: widget.icono,
      size: GestionFormSize.small,
      formKey: _formKey,
      destructive: widget.destructivo,
      saveLabel: widget.boton,
      onSave: _guardar,
      children: <Widget>[
        GestionFormRow(
          label: widget.etiqueta,
          required: true,
          multiline: true,
          child: GestionTextField(
            controller: _motivo,
            maxLines: 3,
            hint: widget.pista,
            validator: GestionFormStyle.requerido,
          ),
        ),
      ],
    );
  }
}
