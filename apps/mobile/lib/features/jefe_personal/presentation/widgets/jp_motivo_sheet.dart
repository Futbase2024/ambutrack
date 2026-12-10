import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Hoja inferior que pide un motivo obligatorio. Devuelve el texto o null si se cancela.
Future<String?> pedirMotivoJefatura(
  BuildContext context, {
  required String titulo,
  required String descripcion,
  required String confirmar,
  Color color = AppColors.error,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    useRootNavigator: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (BuildContext _) => _MotivoSheet(titulo: titulo, descripcion: descripcion, confirmar: confirmar, color: color),
  );
}

class _MotivoSheet extends StatefulWidget {
  const _MotivoSheet({required this.titulo, required this.descripcion, required this.confirmar, required this.color});

  final String titulo;
  final String descripcion;
  final String confirmar;
  final Color color;

  @override
  State<_MotivoSheet> createState() => _MotivoSheetState();
}

class _MotivoSheetState extends State<_MotivoSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _valido => _controller.text.trim().length >= 3;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(widget.titulo, style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
            const SizedBox(height: 6),
            Text(widget.descripcion, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 2,
              maxLines: 4,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: 'Motivo (obligatorio)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _valido ? () => Navigator.of(context).pop(_controller.text.trim()) : null,
                    style: FilledButton.styleFrom(backgroundColor: widget.color, minimumSize: const Size.fromHeight(48)),
                    child: Text(widget.confirmar),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
