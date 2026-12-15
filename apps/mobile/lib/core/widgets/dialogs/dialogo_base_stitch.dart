import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// Esqueleto visual común de los diálogos (rediseño Stitch).
///
/// Tarjeta blanca compacta con icono en círculo tintado, título,
/// mensaje centrado y una fila de acciones.
class DialogoBaseStitch extends StatelessWidget {
  const DialogoBaseStitch({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.actions,
    this.messageMaxLines,
    this.shadowColor,
    super.key,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final List<Widget> actions;
  final int? messageMaxLines;
  final Color? shadowColor;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: (shadowColor ?? AppColors.gray900).withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _IconoCircular(icon: icon, color: iconColor),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.gray900,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  maxLines: messageMaxLines,
                  overflow: messageMaxLines != null ? TextOverflow.ellipsis : null,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.gray500,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                _FilaAcciones(actions: actions),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IconoCircular extends StatelessWidget {
  const _IconoCircular({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 30, color: color),
    );
  }
}

class _FilaAcciones extends StatelessWidget {
  const _FilaAcciones({required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = <Widget>[];
    for (int i = 0; i < actions.length; i++) {
      if (i > 0) {
        children.add(const SizedBox(width: 12));
      }
      children.add(Expanded(child: actions[i]));
    }
    return Row(children: children);
  }
}

/// Botón principal relleno del diálogo.
class BotonDialogoPrincipal extends StatelessWidget {
  const BotonDialogoPrincipal({
    required this.label,
    required this.color,
    required this.onPressed,
    super.key,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Botón secundario (fondo gris claro con borde) del diálogo.
class BotonDialogoSecundario extends StatelessWidget {
  const BotonDialogoSecundario({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.gray50,
        foregroundColor: AppColors.gray900,
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: AppColors.gray200),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }
}
