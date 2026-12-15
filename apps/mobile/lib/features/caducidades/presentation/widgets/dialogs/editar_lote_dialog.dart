import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/widgets/dialogs/dialogs.dart';
import 'caducidad_dialog_parts.dart';
import 'editar_caducidad_campos.dart';

/// Guarda los cambios de un lote; devuelve el mensaje de error o null si fue bien
typedef GuardarLote = Future<String?> Function({String? lote, DateTime? fechaCaducidad, required int cantidad});

/// Formulario para corregir lote, caducidad y unidades de un lote del vehículo
class EditarLoteDialog extends StatefulWidget {
  const EditarLoteDialog({super.key, required this.lote, required this.productoNombre, required this.onGuardar});

  final LoteVehiculoEntity lote;
  final String productoNombre;
  final GuardarLote onGuardar;

  @override
  State<EditarLoteDialog> createState() => _EditarLoteDialogState();
}

class _EditarLoteDialogState extends State<EditarLoteDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _lote = TextEditingController(text: widget.lote.lote ?? '');
  late final TextEditingController _cantidad = TextEditingController(text: widget.lote.cantidad.toString());
  late DateTime? _fecha = widget.lote.fechaCaducidad;
  bool _guardando = false;

  @override
  void dispose() {
    _lote.dispose();
    _cantidad.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final DateTime hoy = DateTime.now();
    final DateTime? f = await showDatePicker(
      context: context,
      initialDate: _fecha ?? hoy,
      firstDate: DateTime(hoy.year - 5),
      lastDate: hoy.add(const Duration(days: 3650)),
      locale: const Locale('es', 'ES'),
    );
    if (f != null) {
      setState(() => _fecha = f);
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _guardando = true);
    final String? error = await widget.onGuardar(
      lote: _lote.text.trim(),
      fechaCaducidad: _fecha,
      cantidad: int.parse(_cantidad.text),
    );
    if (!mounted) {
      return;
    }
    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _guardando = false);
    await showProfessionalResultDialog(
      context,
      title: 'Error',
      message: error,
      icon: Icons.error_outline,
      iconColor: AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CaducidadDialogShell(
      overlay: _guardando ? const EditarCaducidadGuardandoOverlay() : null,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CaducidadDialogHeader(
              icon: Icons.edit_calendar_outlined,
              color: AppColors.secondary,
              title: 'Editar lote',
              subtitle: widget.productoNombre,
            ),
            const SizedBox(height: 20),
            EditarCaducidadCampo(label: 'Lote', controller: _lote, hintText: 'Número de lote', icon: Icons.qr_code),
            const CaducidadDialogLabel('Caducidad', color: AppColors.gray900),
            EditarCaducidadSelectorFecha(fecha: _fecha, onTap: _elegirFecha),
            const SizedBox(height: AppSizes.spacingMedium),
            EditarCaducidadCampo(
              label: 'Unidades',
              controller: _cantidad,
              hintText: 'Unidades del lote',
              icon: Icons.numbers,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              espacioInferior: false,
              validator: (String? v) => int.tryParse(v ?? '') == null ? 'Indica las unidades' : null,
            ),
            const SizedBox(height: AppSizes.spacingLarge),
            CaducidadDialogBotones(
              isProcessing: _guardando,
              confirmLabel: 'Actualizar',
              color: AppColors.secondary,
              cancelResult: false,
              onConfirm: _guardar,
            ),
          ],
        ),
      ),
    );
  }
}

