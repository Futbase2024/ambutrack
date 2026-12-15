import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/app_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Abre la configuración de avisos de fin y exceso de jornada de la empresa
Future<void> mostrarConfigJornadaDialog(
  BuildContext context, {
  required Future<ConfigJornadaEntity> Function() cargar,
  required Future<ConfigJornadaEntity> Function(ConfigJornadaEntity config) guardar,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => ConfigJornadaDialog(cargar: cargar, guardar: guardar),
  );
}

/// Formulario de avisos de jornada (empresas.configuracion->'jornada')
class ConfigJornadaDialog extends StatefulWidget {
  const ConfigJornadaDialog({required this.cargar, required this.guardar, super.key});

  final Future<ConfigJornadaEntity> Function() cargar;
  final Future<ConfigJornadaEntity> Function(ConfigJornadaEntity config) guardar;

  @override
  State<ConfigJornadaDialog> createState() => _ConfigJornadaDialogState();
}

class _ConfigJornadaDialogState extends State<ConfigJornadaDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _previo = TextEditingController();
  final TextEditingController _intervalo = TextEditingController();
  final TextEditingController _max = TextEditingController();
  final TextEditingController _tolerancia = TextEditingController();
  final TextEditingController _coordinacion = TextEditingController();
  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[_previo, _intervalo, _max, _tolerancia, _coordinacion]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _cargar() async {
    ConfigJornadaEntity config = const ConfigJornadaEntity();
    try {
      config = await widget.cargar();
    } catch (e) {
      debugPrint('⚠️ ConfigJornadaDialog: valores por defecto ($e)');
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _previo.text = '${config.avisoPrevioMin}';
      _intervalo.text = '${config.intervaloMin}';
      _max.text = '${config.maxAvisos}';
      _tolerancia.text = '${config.toleranciaMin}';
      _coordinacion.text = '${config.avisoCoordinacionMin}';
      _cargando = false;
    });
  }

  Future<void> _guardar() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _guardando = true);
    final ConfigJornadaEntity config = ConfigJornadaEntity(
      avisoPrevioMin: int.parse(_previo.text),
      intervaloMin: int.parse(_intervalo.text),
      maxAvisos: int.parse(_max.text),
      toleranciaMin: int.parse(_tolerancia.text),
      avisoCoordinacionMin: int.parse(_coordinacion.text),
    );
    try {
      await widget.guardar(config);
      if (!mounted) {
        return;
      }
      // El contexto del diálogo deja de ser válido al cerrarlo: se usa el del Navigator
      final NavigatorState navigator = Navigator.of(context)..pop();
      await showResultDialog(
        context: navigator.context,
        title: 'Configuración guardada',
        message: 'Los nuevos avisos se aplicarán a las jornadas que se inicien a partir de ahora.',
        type: ResultType.success,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _guardando = false);
      await showResultDialog(
        context: context,
        title: 'Error al guardar',
        message: 'No se pudo guardar la configuración de avisos de jornada.',
        details: '$e',
        type: ResultType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Avisos de fin de jornada',
      icon: Icons.notifications_active_outlined,
      type: AppDialogType.edit,
      maxWidth: 560,
      content: _cargando
          ? const SizedBox(height: 200, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
          : Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const _Explicacion(),
                  _CampoMinutos(controller: _previo, label: 'Aviso previo a la salida', min: 0, max: 120,
                      ayuda: 'Minutos antes de la hora de salida (0 = sin aviso previo)'),
                  _CampoMinutos(controller: _intervalo, label: 'Repetir aviso cada', min: 5, max: 120,
                      ayuda: 'Minutos entre avisos una vez pasada la hora de salida'),
                  _CampoMinutos(controller: _max, label: 'Número de avisos', min: 0, max: 24, sufijo: 'avisos',
                      ayuda: 'Avisos en el móvil tras la hora de salida'),
                  _CampoMinutos(controller: _tolerancia, label: 'Tolerancia', min: 0, max: 120,
                      ayuda: 'A partir de estos minutos de exceso se pide el motivo al finalizar'),
                  _CampoMinutos(controller: _coordinacion, label: 'Avisar a coordinación a los', min: 15, max: 720,
                      ayuda: 'Minutos de exceso con la jornada abierta para avisar a coordinación'),
                ],
              ),
            ),
      actions: <Widget>[
        OutlinedButton(
          onPressed: _guardando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _cargando || _guardando ? null : _guardar,
          icon: const Icon(Icons.save, size: 18),
          label: Text(_guardando ? 'Guardando...' : 'Actualizar'),
        ),
      ],
    );
  }
}

class _Explicacion extends StatelessWidget {
  const _Explicacion();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'El móvil avisa al trabajador al llegar su hora de salida y cada X minutos si sigue con la '
        'jornada abierta. Si se supera el umbral de coordinación, se notifica a jefaturas y coordinación '
        '(salvo que tenga un traslado en curso).',
        style: TextStyle(fontSize: 13, color: AppColors.gray700, height: 1.4),
      ),
    );
  }
}

class _CampoMinutos extends StatelessWidget {
  const _CampoMinutos({
    required this.controller,
    required this.label,
    required this.min,
    required this.max,
    required this.ayuda,
    this.sufijo = 'min',
  });

  final TextEditingController controller;
  final String label;
  final int min;
  final int max;
  final String ayuda;
  final String sufijo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: label,
          helperText: ayuda,
          suffixText: sufijo,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        validator: (String? v) {
          final int? n = int.tryParse(v ?? '');
          return n == null || n < min || n > max ? 'Entre $min y $max' : null;
        },
      ),
    );
  }
}
