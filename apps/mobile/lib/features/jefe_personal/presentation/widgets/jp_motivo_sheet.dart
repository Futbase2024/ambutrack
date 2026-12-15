import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Hoja inferior que pide un motivo obligatorio. Devuelve el texto o null si se cancela.
Future<String?> pedirMotivoJefatura(
  BuildContext context, {
  required String titulo,
  required String descripcion,
  required String confirmar,
  Color color = AppColors.emergency,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    useRootNavigator: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (BuildContext _) =>
        _MotivoSheet(titulo: titulo, descripcion: descripcion, confirmar: confirmar, color: color),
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
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.outline, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(widget.titulo, style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Cerrar',
                  icon: const Icon(Icons.close_rounded, color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
            Text(widget.descripcion, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 3,
              maxLines: 5,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Motivo (obligatorio)',
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.outline),
                ),
              ),
            ),
            const SizedBox(height: 4),
            FilledButton(
              onPressed: _valido ? () => Navigator.of(context).pop(_controller.text.trim()) : null,
              style: FilledButton.styleFrom(
                backgroundColor: widget.color,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(widget.confirmar),
            ),
          ],
        ),
      ),
    );
  }
}
