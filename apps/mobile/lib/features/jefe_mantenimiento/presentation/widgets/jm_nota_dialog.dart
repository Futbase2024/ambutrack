import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Diálogo para escribir la nota de un vencimiento. Devuelve el texto (vacío = borrar) o null si se cancela.
Future<String?> mostrarNotaDialog(BuildContext context, {required String inicial}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _NotaDialog(inicial: inicial),
  );
}

class _NotaDialog extends StatefulWidget {
  const _NotaDialog({required this.inicial});

  final String inicial;

  @override
  State<_NotaDialog> createState() => _NotaDialogState();
}

class _NotaDialogState extends State<_NotaDialog> {
  late final TextEditingController _texto = TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ButtonStyle forma = ButtonStyle(
      padding: const WidgetStatePropertyAll<EdgeInsets>(EdgeInsets.symmetric(vertical: 14)),
      shape: WidgetStatePropertyAll<OutlinedBorder>(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
    );
    return SafeArea(
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(Icons.sticky_note_2_outlined, size: 48, color: AppColors.primary),
              ),
              const SizedBox(height: 20),
              Text(
                'Nota del vencimiento',
                textAlign: TextAlign.center,
                style: AppTextStyles.title.copyWith(color: AppColors.gray900),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _texto,
                autofocus: true,
                minLines: 3,
                maxLines: 6,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: 'Ej.: cita de ITV pedida para el día 12',
                  filled: true,
                  fillColor: AppColors.surfaceSubtle,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      style: forma,
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: forma.copyWith(backgroundColor: const WidgetStatePropertyAll<Color>(AppColors.primary)),
                      onPressed: () => Navigator.of(context).pop(_texto.text),
                      child: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
