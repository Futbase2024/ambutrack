import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Opción de [JmSegmentos]: valor, texto y contador
class JmSegmento<T> {
  const JmSegmento({required this.valor, required this.etiqueta, required this.cantidad});

  final T valor;
  final String etiqueta;
  final int cantidad;
}

/// Control segmentado estilo iOS: fondo gris, opción elegida en blanco con su contador
class JmSegmentos<T> extends StatelessWidget {
  const JmSegmentos({super.key, required this.opciones, required this.elegido, required this.onElegir});

  final List<JmSegmento<T>> opciones;
  final T elegido;
  final ValueChanged<T> onElegir;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: <Widget>[
          for (final JmSegmento<T> o in opciones)
            Expanded(
              child: _Opcion(opcion: o, activa: o.valor == elegido, onTap: () => onElegir(o.valor)),
            ),
        ],
      ),
    );
  }
}

class _Opcion<T> extends StatelessWidget {
  const _Opcion({required this.opcion, required this.activa, required this.onTap});

  final JmSegmento<T> opcion;
  final bool activa;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: activa ? AppColors.surfaceCard : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: activa
              ? <BoxShadow>[
                  BoxShadow(
                    color: AppColors.onSurface.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Flexible(
              child: Text(
                opcion.etiqueta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: activa ? AppColors.primary : AppColors.onSurface,
                  fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: activa ? AppColors.primary : AppColors.outline,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${opcion.cantidad}',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11,
                  color: activa ? Colors.white : AppColors.onSurfaceMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
