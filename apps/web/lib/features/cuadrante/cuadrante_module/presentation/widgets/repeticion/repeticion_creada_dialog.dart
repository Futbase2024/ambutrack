import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Resultado de repetir un turno o copiar semanas, con opción de deshacer.
/// Devuelve true si el usuario pulsa "Deshacer".
Future<bool> showRepeticionCreadaDialog({
  required BuildContext context,
  required int creados,
  String titulo = 'Turno repetido',
}) async {
  final bool? deshacer = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => _RepeticionCreadaDialog(creados: creados, titulo: titulo),
  );
  return deshacer ?? false;
}

class _RepeticionCreadaDialog extends StatelessWidget {
  const _RepeticionCreadaDialog({required this.creados, required this.titulo});

  final int creados;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.check_circle_outline, size: 48, color: AppColors.success),
                ),
                const SizedBox(height: 20),
                Text(
                  titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
                const SizedBox(height: 12),
                Text(
                  'Se han creado $creados turnos.\n\nSi te has equivocado, puedes deshacerlo ahora y se '
                  'eliminarán todos los turnos que se acaban de crear.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, color: AppColors.gray700, height: 1.4),
                ),
                const SizedBox(height: 24),
                const _Botones(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Botones extends StatelessWidget {
  const _Botones();

  static final RoundedRectangleBorder _forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.undo, size: 18),
            label: const Text('Deshacer', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: _forma,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: _forma,
            ),
            child: const Text('Entendido', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }
}
