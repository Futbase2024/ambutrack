import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Datos de un fichaje manual a añadir
class NuevoFichaje {
  const NuevoFichaje({required this.fechaHora, required this.motivo});

  final DateTime fechaHora;
  final String motivo;
}

/// Pide fecha, hora y motivo para añadir una entrada o salida manual
Future<NuevoFichaje?> showAnadirFichajeDialog(BuildContext context, JornadaDia jornada, String tipo) {
  return showDialog<NuevoFichaje>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _AnadirFichajeDialog(jornada: jornada, tipo: tipo),
  );
}

/// Pide un motivo obligatorio (anular, justificar, descartar)
Future<String?> showMotivoDialog(
  BuildContext context, {
  required String titulo,
  required String descripcion,
  required String confirmar,
  required IconData icono,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) =>
        _MotivoDialog(titulo: titulo, descripcion: descripcion, confirmar: confirmar, icono: icono),
  );
}

String? _validarMotivo(String? v) =>
    (v == null || v.trim().length < 4) ? 'Indica el motivo (queda registrado en la auditoría)' : null;

class _AnadirFichajeDialog extends StatefulWidget {
  const _AnadirFichajeDialog({required this.jornada, required this.tipo});

  final JornadaDia jornada;
  final String tipo;

  @override
  State<_AnadirFichajeDialog> createState() => _AnadirFichajeDialogState();
}

class _AnadirFichajeDialogState extends State<_AnadirFichajeDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late DateTime _fecha = widget.jornada.fecha;
  late final TextEditingController _hora = TextEditingController(text: _horaSugerida());
  final TextEditingController _motivo = TextEditingController();

  bool get _entrada => widget.tipo == 'entrada';

  /// Hora del turno planificado como sugerencia
  String _horaSugerida() {
    final DateTime? h = _entrada ? widget.jornada.inicioPlan : widget.jornada.finPlan;
    return h == null ? '' : JornadaFormato.hora(h);
  }

  @override
  void initState() {
    super.initState();
    final DateTime? fin = widget.jornada.finPlan;
    if (!_entrada && fin != null) {
      _fecha = DateTime(fin.year, fin.month, fin.day);
    }
  }

  @override
  void dispose() {
    _hora.dispose();
    _motivo.dispose();
    super.dispose();
  }

  static String? _validarHora(String? v) {
    final RegExpMatch? m = RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$').firstMatch(v?.trim() ?? '');
    return m == null ? 'Formato HH:mm' : null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final List<String> p = _hora.text.trim().split(':');
    final DateTime fechaHora = DateTime(_fecha.year, _fecha.month, _fecha.day, int.parse(p[0]), int.parse(p[1]));
    Navigator.of(context).pop(NuevoFichaje(fechaHora: fechaHora, motivo: _motivo.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return GestionFormDialog(
      title: _entrada ? 'Añadir entrada manual' : 'Añadir salida manual',
      subtitle:
          '${widget.jornada.personal.nombreCompleto.toUpperCase()} · '
          '${JornadaFormato.fechaCorta(widget.jornada.fecha)}',
      icon: _entrada ? Icons.login : Icons.logout,
      formKey: _formKey,
      size: GestionFormSize.small,
      saveLabel: 'Guardar',
      onSave: _guardar,
      children: <Widget>[
        const GestionFormSection(title: 'Fichaje', first: true),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Fecha',
              required: true,
              child: GestionDateField(
                value: _fecha,
                required: true,
                onChanged: (DateTime? v) => setState(() => _fecha = v ?? _fecha),
              ),
            ),
            GestionFormRow(
              label: 'Hora',
              required: true,
              child: GestionTextField(
                controller: _hora,
                hint: '07:00',
                validator: _validarHora,
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp('[0-9:]'))],
              ),
            ),
          ],
        ),
        GestionFormRow(
          label: 'Motivo',
          required: true,
          multiline: true,
          child: GestionTextField(
            controller: _motivo,
            hint: 'Ej: olvidó fichar la salida, confirmado con coordinación',
            maxLines: 3,
            validator: _validarMotivo,
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'El fichaje quedará marcado como manual, con tu usuario y el motivo. El original nunca se modifica.',
            style: TextStyle(fontSize: 12, color: AppColors.gray500),
          ),
        ),
      ],
    );
  }
}

class _MotivoDialog extends StatefulWidget {
  const _MotivoDialog({required this.titulo, required this.descripcion, required this.confirmar, required this.icono});

  final String titulo;
  final String descripcion;
  final String confirmar;
  final IconData icono;

  @override
  State<_MotivoDialog> createState() => _MotivoDialogState();
}

class _MotivoDialogState extends State<_MotivoDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_motivo.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestionFormDialog(
      title: widget.titulo,
      subtitle: widget.descripcion,
      icon: widget.icono,
      formKey: _formKey,
      size: GestionFormSize.small,
      saveLabel: widget.confirmar,
      onSave: _guardar,
      children: <Widget>[
        GestionFormRow(
          label: 'Motivo',
          required: true,
          multiline: true,
          child: GestionTextField(
            controller: _motivo,
            hint: 'Queda registrado en la auditoría',
            maxLines: 3,
            validator: _validarMotivo,
          ),
        ),
      ],
    );
  }
}
