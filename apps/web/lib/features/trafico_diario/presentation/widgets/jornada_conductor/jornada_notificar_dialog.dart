import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_notificar_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_notificar_plantillas.dart';
import 'package:material_ui/material_ui.dart';

export 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_notificar_plantillas.dart'
    show MensajeConductor;

/// Redacta el mensaje que se enviará al móvil del conductor.
/// Devuelve título + mensaje, o null si se cancela.
class JornadaNotificarDialog extends StatefulWidget {
  const JornadaNotificarDialog({required this.nombre, super.key});

  final String nombre;

  static Future<MensajeConductor?> show(BuildContext context, {required String nombre}) =>
      showDialog<MensajeConductor>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) => JornadaNotificarDialog(nombre: nombre),
      );

  @override
  State<JornadaNotificarDialog> createState() => _JornadaNotificarDialogState();
}

class _JornadaNotificarDialogState extends State<JornadaNotificarDialog> {
  static const int _maxCaracteres = 500;

  final TextEditingController _texto = TextEditingController();
  PrioridadMensaje _prioridad = PrioridadMensaje.normal;

  bool get _valido => _texto.text.trim().isNotEmpty;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _aplicarPlantilla(String plantilla) {
    setState(() {
      _texto.value = TextEditingValue(
        text: plantilla,
        selection: TextSelection.collapsed(offset: plantilla.length),
      );
    });
  }

  void _enviar() {
    if (!_valido) {
      return;
    }
    Navigator.of(context).pop(
      MensajeConductor(titulo: _prioridad.tituloPush, mensaje: _texto.text.trim(), prioridad: _prioridad),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              NotificarCabecera(nombre: widget.nombre, onCerrar: () => Navigator.of(context).pop()),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const NotificarSeccion('Prioridad'),
                      NotificarSelectorPrioridad(
                        valor: _prioridad,
                        onChanged: (PrioridadMensaje p) => setState(() => _prioridad = p),
                      ),
                      const SizedBox(height: 20),
                      const NotificarSeccion('Mensajes rápidos'),
                      NotificarPlantillas(onSeleccionar: _aplicarPlantilla),
                      const SizedBox(height: 20),
                      const NotificarSeccion('Mensaje'),
                      _CampoMensaje(controller: _texto, color: _prioridad.color, onChanged: () => setState(() {})),
                      const SizedBox(height: 12),
                      const NotificarSeccion('Vista previa en el móvil'),
                      NotificarVistaPrevia(prioridad: _prioridad, mensaje: _texto.text),
                    ],
                  ),
                ),
              ),
              _PieAcciones(
                prioridad: _prioridad,
                onCancelar: () => Navigator.of(context).pop(),
                onEnviar: _valido ? _enviar : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CampoMensaje extends StatelessWidget {
  const _CampoMensaje({required this.controller, required this.color, required this.onChanged});

  final TextEditingController controller;
  final Color color;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: true,
      minLines: 3,
      maxLines: 5,
      maxLength: _JornadaNotificarDialogState._maxCaracteres,
      textInputAction: TextInputAction.newline,
      onChanged: (_) => onChanged(),
      style: const TextStyle(fontSize: 14, color: AppColors.gray900),
      decoration: InputDecoration(
        hintText: 'Escribe el mensaje o elige uno rápido…',
        hintStyle: const TextStyle(color: AppColors.gray400),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.all(14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.gray300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: 1.5),
        ),
      ),
    );
  }
}

class _PieAcciones extends StatelessWidget {
  const _PieAcciones({required this.prioridad, required this.onCancelar, required this.onEnviar});

  final PrioridadMensaje prioridad;
  final VoidCallback onCancelar;
  final VoidCallback? onEnviar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
      decoration: const BoxDecoration(
        color: AppColors.gray50,
        border: Border(top: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton(
              onPressed: onCancelar,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.gray700,
                side: const BorderSide(color: AppColors.gray300),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Cancelar', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: onEnviar,
              style: FilledButton.styleFrom(
                backgroundColor: prioridad.color,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.gray200,
                disabledForegroundColor: AppColors.gray500,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.send_rounded, size: 18),
              label: Text(
                prioridad == PrioridadMensaje.normal
                    ? 'Enviar mensaje'
                    : 'Enviar ${prioridad.etiqueta.toLowerCase()}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
