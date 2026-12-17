import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:flutter/material.dart';

/// Resultado del diálogo de gestión de una alerta
class AlertaGestionResultado {
  const AlertaGestionResultado({this.hasta, this.nota});

  final DateTime? hasta;
  final String? nota;
}

/// Abre el diálogo para posponer una alerta (con fecha) o editar su nota.
/// Devuelve null si se cancela.
Future<AlertaGestionResultado?> showAlertaGestionDialog(
  BuildContext context, {
  required AlertaMantenimientoEntity alerta,
  required bool posponer,
}) {
  return showDialog<AlertaGestionResultado>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) => AlertaGestionDialog(alerta: alerta, posponer: posponer),
  );
}

/// Pide la fecha (y nota opcional) para posponer [cantidad] alertas a la vez.
/// Devuelve null si se cancela.
Future<AlertaGestionResultado?> showPosponerAlertasDialog(BuildContext context, {required int cantidad}) {
  return showDialog<AlertaGestionResultado>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) => AlertaGestionDialog(posponer: true, cantidad: cantidad),
  );
}

/// Formulario para posponer (fecha obligatoria + nota opcional) o anotar una alerta
class AlertaGestionDialog extends StatefulWidget {
  const AlertaGestionDialog({required this.posponer, this.alerta, this.cantidad = 1, super.key});

  /// Alerta gestionada; null en la acción masiva (ver [cantidad])
  final AlertaMantenimientoEntity? alerta;
  final bool posponer;

  /// Número de alertas afectadas (acción masiva)
  final int cantidad;

  @override
  State<AlertaGestionDialog> createState() => _AlertaGestionDialogState();
}

class _AlertaGestionDialogState extends State<AlertaGestionDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nota = TextEditingController(text: widget.alerta?.nota ?? '');
  DateTime? _hasta;

  DateTime get _manana {
    final DateTime hoy = DateTime.now();
    return DateTime(hoy.year, hoy.month, hoy.day + 1);
  }

  @override
  void initState() {
    super.initState();
    if (widget.posponer) {
      _hasta = DateTime(_manana.year, _manana.month, _manana.day + 6);
    }
  }

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context).pop(AlertaGestionResultado(hasta: _hasta, nota: _nota.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final AlertaMantenimientoEntity? a = widget.alerta;
    final String titulo = widget.posponer
        ? (a == null ? 'Posponer ${widget.cantidad} alertas' : 'Posponer alerta')
        : 'Nota de la alerta';
    return SafeArea(
      child: GestionFormDialog(
        title: titulo,
        subtitle: a == null
            ? null
            : (a.vehiculoMatricula == null ? a.tipo.displayName : '${a.tipo.displayName} · ${a.vehiculoMatricula}'),
        icon: widget.posponer ? Icons.snooze_outlined : Icons.sticky_note_2_outlined,
        size: GestionFormSize.small,
        formKey: _formKey,
        isEditing: true,
        saveLabel: widget.posponer ? 'Posponer' : 'Guardar nota',
        onSave: _guardar,
        children: <Widget>[
          GestionFormSection(
            title: a?.detalle ?? 'Volverán a pendiente en la fecha indicada o si pasan a críticas',
            first: true,
          ),
          if (widget.posponer)
            GestionFormRow(
              label: 'Hasta',
              required: true,
              child: GestionDateField(
                value: _hasta,
                required: true,
                firstDate: _manana,
                lastDate: DateTime(_manana.year + 1, _manana.month, _manana.day),
                onChanged: (DateTime? v) => setState(() => _hasta = v),
              ),
            ),
          GestionFormRow(
            label: 'Nota',
            multiline: true,
            child: GestionTextField(
              controller: _nota,
              maxLines: 3,
              maxLength: 500,
              hint: widget.posponer ? 'Motivo (p. ej. cita pedida en la ITV)' : 'Nota interna sobre la alerta',
            ),
          ),
        ],
      ),
    );
  }
}
