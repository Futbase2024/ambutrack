import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'jp_acciones.dart';

/// Aviso ámbar del impacto en la cobertura ("Deja 1 hueco el 23/12 turno noche")
class JpAvisoCobertura extends StatelessWidget {
  const JpAvisoCobertura({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.warning_rounded, size: 18, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(texto, style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
          ),
        ],
      ),
    );
  }
}

/// "Ver justificante adjunto": lo abre con una URL temporal si está en Storage
class JpJustificanteBoton extends StatelessWidget {
  const JpJustificanteBoton({super.key, required this.referencia});

  /// Ruta o URL del documento; null = solo se sabe que existe
  final String? referencia;

  @override
  Widget build(BuildContext context) {
    final String? ref = referencia;
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: ref == null ? null : () => abrirJustificante(context, ref),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.attach_file_rounded, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  ref == null ? 'Justificante adjunto' : 'Ver justificante adjunto',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
