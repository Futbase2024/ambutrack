import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/error_mapper.dart';
import '../../../../../core/widgets/dialogs/dialogs.dart';
import 'caducidad_dialog_parts.dart';

/// Diálogo para solicitar reposición de un item caducado o próximo a caducar
///
/// Características:
/// - barrierDismissible: false (lo fija quien lo abre)
/// - Validaciones de cantidad y motivo
/// - Loading state
class SolicitudReposicionDialog extends StatefulWidget {
  const SolicitudReposicionDialog({
    super.key,
    required this.productoNombre,
    required this.cantidadActual,
    required this.onSolicitar,
  });

  final String productoNombre;
  final int cantidadActual;
  final Future<void> Function(int cantidad, String motivo) onSolicitar;

  @override
  State<SolicitudReposicionDialog> createState() => _SolicitudReposicionDialogState();
}

class _SolicitudReposicionDialogState extends State<SolicitudReposicionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _cantidadController = TextEditingController();
  final _motivoController = TextEditingController();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // Sugerir cantidad actual como default
    _cantidadController.text = widget.cantidadActual.toString();
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    _motivoController.dispose();
    super.dispose();
  }

  Future<void> _onSolicitar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isProcessing = true);

    try {
      final int cantidad = int.parse(_cantidadController.text);
      final String motivo = _motivoController.text.trim();

      await widget.onSolicitar(cantidad, motivo);

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      debugPrint('❌ Error al solicitar reposición: $e');
      if (!mounted) return;
      setState(() => _isProcessing = false);
      await showProfessionalResultDialog(
        context,
        title: 'Error',
        message: ErrorMapper.mensaje(e, accion: 'solicitar la reposición'),
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return CaducidadDialogShell(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CaducidadDialogHeader(
              icon: Icons.refresh,
              color: AppColors.primary,
              title: 'Solicitar Reposición',
            ),
            const SizedBox(height: 20),
            const CaducidadDialogLabel('Producto'),
            _ProductoResumen(nombre: widget.productoNombre),
            const SizedBox(height: 20),
            const CaducidadDialogLabel('Cantidad a solicitar'),
            TextFormField(
              controller: _cantidadController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              decoration: caducidadInputDecoration(hintText: 'Ingrese cantidad', prefixIcon: Icons.numbers),
              validator: _validarCantidad,
            ),
            const SizedBox(height: 20),
            const CaducidadDialogLabel('Motivo'),
            TextFormField(
              controller: _motivoController,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              maxLines: 3,
              decoration: caducidadInputDecoration(hintText: 'Describa el motivo de la solicitud'),
              validator: _validarMotivo,
            ),
            const SizedBox(height: AppSizes.spacingLarge),
            CaducidadDialogBotones(
              isProcessing: _isProcessing,
              confirmLabel: 'Solicitar',
              color: AppColors.primary,
              cancelResult: false,
              onConfirm: _onSolicitar,
            ),
          ],
        ),
      ),
    );
  }

  String? _validarCantidad(String? value) {
    if (value == null || value.isEmpty) {
      return 'Ingrese la cantidad';
    }
    final int? cantidad = int.tryParse(value);
    if (cantidad == null || cantidad <= 0) {
      return 'Cantidad debe ser mayor a 0';
    }
    return null;
  }

  String? _validarMotivo(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingrese el motivo';
    }
    if (value.trim().length < 10) {
      return 'Motivo debe tener al menos 10 caracteres';
    }
    return null;
  }
}

/// Recuadro de solo lectura con el nombre del producto
class _ProductoResumen extends StatelessWidget {
  const _ProductoResumen({required this.nombre});

  final String nombre;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, size: 20, color: AppColors.gray600),
          const SizedBox(width: 12),
          Expanded(child: Text(nombre, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}
