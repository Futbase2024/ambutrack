import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Pide un motivo obligatorio (rechazo, baja...). Devuelve el texto o null si se cancela
Future<String?> pedirMotivoJm(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required String confirmar,
  Color color = AppColors.error,
  IconData icono = Icons.block,
}) {
  return showDialog<String>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (_) => _MotivoDialog(titulo: titulo, mensaje: mensaje, confirmar: confirmar, color: color, icono: icono),
  );
}

class _MotivoDialog extends StatefulWidget {
  const _MotivoDialog({
    required this.titulo,
    required this.mensaje,
    required this.confirmar,
    required this.color,
    required this.icono,
  });

  final String titulo;
  final String mensaje;
  final String confirmar;
  final Color color;
  final IconData icono;

  @override
  State<_MotivoDialog> createState() => _MotivoDialogState();
}

class _MotivoDialogState extends State<_MotivoDialog> {
  final TextEditingController _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool valido = _texto.text.trim().isNotEmpty;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: widget.color.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(widget.icono, size: 48, color: widget.color),
              ),
              const SizedBox(height: 20),
              Text(widget.titulo, textAlign: TextAlign.center, style: AppTextStyles.title),
              const SizedBox(height: 12),
              Text(
                widget.mensaje,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: AppColors.gray700, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _texto,
                autofocus: true,
                maxLines: 3,
                textInputAction: TextInputAction.newline,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Motivo', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 24),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: valido ? () => Navigator.of(context).pop(_texto.text.trim()) : null,
                      style: FilledButton.styleFrom(backgroundColor: widget.color, minimumSize: const Size(0, 48)),
                      child: Text(widget.confirmar),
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
