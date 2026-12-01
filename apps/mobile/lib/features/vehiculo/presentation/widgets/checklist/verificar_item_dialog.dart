import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'resultado_option.dart';

/// Resultado devuelto por el diálogo de verificación de un item.
class VerificacionItemResultado {
  const VerificacionItemResultado({required this.resultado, this.observaciones});

  final ResultadoItem resultado;
  final String? observaciones;
}

/// Color asociado a cada resultado de verificación.
Color colorResultado(ResultadoItem resultado) {
  switch (resultado) {
    case ResultadoItem.presente:
      return AppColors.success;
    case ResultadoItem.ausente:
      return AppColors.error;
    case ResultadoItem.noAplica:
      return AppColors.gray500;
  }
}

/// Abre el diálogo para verificar un item. Devuelve `null` si se cancela.
Future<VerificacionItemResultado?> showVerificarItemDialog(
  BuildContext context, {
  required ItemChecklistEntity item,
}) {
  return showDialog<VerificacionItemResultado>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _VerificarItemDialog(item: item),
  );
}

class _VerificarItemDialog extends StatefulWidget {
  const _VerificarItemDialog({required this.item});

  final ItemChecklistEntity item;

  @override
  State<_VerificarItemDialog> createState() => _VerificarItemDialogState();
}

class _VerificarItemDialogState extends State<_VerificarItemDialog> {
  late ResultadoItem _resultado = widget.item.resultado;
  late final TextEditingController _observacionesController =
      TextEditingController(text: widget.item.observaciones ?? '');

  @override
  void dispose() {
    _observacionesController.dispose();
    super.dispose();
  }

  void _guardar() {
    final String texto = _observacionesController.text.trim();
    Navigator.of(context).pop(
      VerificacionItemResultado(resultado: _resultado, observaciones: texto.isEmpty ? null : texto),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ItemChecklistEntity item = widget.item;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      backgroundColor: Colors.white,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.paddingLarge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _DialogCabecera(),
              const SizedBox(height: 20),
              _ItemInfo(item: item),
              const SizedBox(height: 20),
              Text(
                'Resultado de la verificación:',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray900, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              ResultadoSelector(seleccionado: _resultado, onChanged: (r) => setState(() => _resultado = r)),
              const SizedBox(height: 20),
              _ObservacionesField(controller: _observacionesController),
              const SizedBox(height: AppSizes.spacingLarge),
              _DialogAcciones(onCancelar: () => Navigator.of(context).pop(), onGuardar: _guardar),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogCabecera extends StatelessWidget {
  const _DialogCabecera();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.checklist, color: AppColors.primary, size: 24),
        ),
        const SizedBox(width: 12),
        const Expanded(child: Text('Verificar Item', style: AppTextStyles.titleSmall)),
      ],
    );
  }
}

class _DialogAcciones extends StatelessWidget {
  const _DialogAcciones({required this.onCancelar, required this.onGuardar});

  final VoidCallback onCancelar;
  final VoidCallback onGuardar;

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    final TextStyle estiloTexto = AppTextStyles.body.copyWith(fontWeight: FontWeight.w600);
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: onCancelar,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
              side: const BorderSide(color: AppColors.gray300),
              shape: forma,
            ),
            child: Text('Cancelar', style: estiloTexto.copyWith(color: AppColors.gray700)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: onGuardar,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
              elevation: 0,
              shape: forma,
            ),
            child: Text('Guardar', style: estiloTexto.copyWith(color: Colors.white)),
          ),
        ),
      ],
    );
  }
}

class _ItemInfo extends StatelessWidget {
  const _ItemInfo({required this.item});

  final ItemChecklistEntity item;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.itemNombre, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
        if (item.cantidadRequerida != null) ...[
          const SizedBox(height: AppSizes.spacingSmall),
          Text(
            'Cantidad requerida: ${item.cantidadRequerida}',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray700),
          ),
        ],
      ],
    );
  }
}

class _ObservacionesField extends StatelessWidget {
  const _ObservacionesField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: 3,
      textInputAction: TextInputAction.newline,
      decoration: InputDecoration(
        labelText: 'Observaciones (opcional)',
        hintText: 'Notas adicionales sobre el item...',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.all(12),
      ),
    );
  }
}
