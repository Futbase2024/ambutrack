import 'package:material_ui/material_ui.dart';
import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import 'caducidad_dialog_parts.dart';
import 'editar_caducidad_campos.dart';

/// Diálogo para editar un item de caducidad
///
/// Permite modificar:
/// - Cantidad actual
/// - Fecha de caducidad
/// - Lote
/// - Ubicación
/// - Observaciones
class EditarCaducidadDialog extends StatefulWidget {
  const EditarCaducidadDialog({
    super.key,
    required this.item,
    required this.onGuardar,
  });

  final StockVehiculoEntity item;
  final Future<void> Function({
    required int cantidadActual,
    DateTime? fechaCaducidad,
    String? lote,
    String? ubicacion,
    String? observaciones,
  }) onGuardar;

  @override
  State<EditarCaducidadDialog> createState() => _EditarCaducidadDialogState();
}

class _EditarCaducidadDialogState extends State<EditarCaducidadDialog> {
  final _formKey = GlobalKey<FormState>();
  final _cantidadController = TextEditingController();
  final _loteController = TextEditingController();
  final _ubicacionController = TextEditingController();
  final _observacionesController = TextEditingController();

  DateTime? _fechaCaducidad;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // Pre-rellenar con valores actuales
    _cantidadController.text = widget.item.cantidadActual.toString();
    _loteController.text = widget.item.lote ?? '';
    _ubicacionController.text = widget.item.ubicacion ?? '';
    _observacionesController.text = widget.item.observaciones ?? '';
    _fechaCaducidad = widget.item.fechaCaducidad;
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    _loteController.dispose();
    _ubicacionController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isProcessing = true);

    try {
      await widget.onGuardar(
        cantidadActual: int.parse(_cantidadController.text),
        fechaCaducidad: _fechaCaducidad,
        lote: _loteController.text.isEmpty ? null : _loteController.text,
        ubicacion: _ubicacionController.text.isEmpty ? null : _ubicacionController.text,
        observaciones: _observacionesController.text.isEmpty ? null : _observacionesController.text,
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      debugPrint('❌ Error al guardar cambios: $e');
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _seleccionarFecha() async {
    final fechaSeleccionada = await showDatePicker(
      context: context,
      initialDate: _fechaCaducidad ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)), // 10 años
      locale: const Locale('es', 'ES'),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.gray900,
            ),
          ),
          child: child!,
        );
      },
    );

    if (fechaSeleccionada != null) {
      setState(() => _fechaCaducidad = fechaSeleccionada);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CaducidadDialogShell(
      overlay: _isProcessing ? const EditarCaducidadGuardandoOverlay() : null,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CaducidadDialogHeader(
              icon: Icons.edit,
              color: AppColors.secondary,
              title: 'Editar Item',
              subtitle: widget.item.productoNombre ?? 'Sin nombre',
            ),
            const SizedBox(height: AppSizes.spacingLarge),
            EditarCaducidadCampo(
              label: 'Cantidad Actual *',
              controller: _cantidadController,
              hintText: 'Cantidad en unidades',
              icon: Icons.inventory_2_outlined,
              keyboardType: TextInputType.number,
              validator: _validarCantidad,
            ),
            const CaducidadDialogLabel('Fecha de Caducidad', color: AppColors.gray900),
            EditarCaducidadSelectorFecha(fecha: _fechaCaducidad, onTap: _seleccionarFecha),
            const SizedBox(height: AppSizes.spacingMedium),
            EditarCaducidadCampo(
              label: 'Lote',
              controller: _loteController,
              hintText: 'Número de lote',
              icon: Icons.qr_code_outlined,
            ),
            EditarCaducidadCampo(
              label: 'Ubicación',
              controller: _ubicacionController,
              hintText: 'Ubicación en el vehículo',
              icon: Icons.location_on_outlined,
            ),
            EditarCaducidadCampo(
              label: 'Observaciones',
              controller: _observacionesController,
              hintText: 'Observaciones adicionales',
              icon: Icons.note_outlined,
              maxLines: 3,
              textInputAction: TextInputAction.newline,
              espacioInferior: false,
            ),
            const SizedBox(height: AppSizes.spacingLarge),
            CaducidadDialogBotones(
              isProcessing: _isProcessing,
              confirmLabel: 'Guardar',
              color: AppColors.secondary,
              spinnerEnConfirmar: false,
              onConfirm: _guardar,
            ),
          ],
        ),
      ),
    );
  }

  String? _validarCantidad(String? value) {
    if (value == null || value.isEmpty) {
      return 'La cantidad es obligatoria';
    }
    final int? cantidad = int.tryParse(value);
    if (cantidad == null || cantidad < 0) {
      return 'Ingresa una cantidad válida';
    }
    return null;
  }
}
