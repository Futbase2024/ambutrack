import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Pide el intervalo de renovación de la ITS (1–120 meses). Devuelve null si se cancela
Future<int?> pedirIntervaloIts(BuildContext context, {required int actual}) {
  return showDialog<int>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (_) => _IntervaloDialog(actual: actual),
  );
}

class _IntervaloDialog extends StatefulWidget {
  const _IntervaloDialog({required this.actual});

  final int actual;

  @override
  State<_IntervaloDialog> createState() => _IntervaloDialogState();
}

class _IntervaloDialogState extends State<_IntervaloDialog> {
  late final TextEditingController _meses = TextEditingController(text: '${widget.actual}');

  int? get _valor {
    final int? m = int.tryParse(_meses.text);
    return m != null && m >= 1 && m <= 120 ? m : null;
  }

  @override
  void dispose() {
    _meses.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(Icons.event_repeat_rounded, size: 48, color: AppColors.primary),
              ),
              const SizedBox(height: 20),
              const Text('Renovación de la ITS', style: AppTextStyles.headline, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                'Cada cuántos meses hay que pasar la ITS de este vehículo (entre 1 y 120).',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: AppColors.onSurfaceMuted, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _meses,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Meses', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 24),
              _Botones(onConfirmar: _valor == null ? null : () => Navigator.of(context).pop(_valor)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Botones extends StatelessWidget {
  const _Botones({required this.onConfirmar});

  final VoidCallback? onConfirmar;

  @override
  Widget build(BuildContext context) {
    final ButtonStyle forma = ButtonStyle(
      padding: const WidgetStatePropertyAll<EdgeInsets>(EdgeInsets.symmetric(vertical: 14)),
      shape: WidgetStatePropertyAll<OutlinedBorder>(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
    );
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: forma,
            child: const Text('Cancelar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: onConfirmar,
            style: forma.copyWith(backgroundColor: const WidgetStatePropertyAll<Color>(AppColors.primary)),
            child: const Text('Guardar'),
          ),
        ),
      ],
    );
  }
}
