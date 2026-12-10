import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Título de sección de las pantallas de jefatura
class JpSeccionTitulo extends StatelessWidget {
  const JpSeccionTitulo(this.texto, {super.key, this.accion});

  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(texto, style: AppTextStyles.titleSmall.copyWith(color: AppColors.onSurface))),
          if (accion != null) accion!,
        ],
      ),
    );
  }
}

/// Indicador numérico (rejilla 2x2 del Inicio)
class JpIndicador extends StatelessWidget {
  const JpIndicador({
    super.key,
    required this.valor,
    required this.etiqueta,
    required this.icono,
    required this.color,
    this.onTap,
  });

  final int valor;
  final String etiqueta;
  final IconData icono;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icono, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('$valor', style: AppTextStyles.headline.copyWith(color: AppColors.onSurface)),
                Text(
                  etiqueta,
                  maxLines: 2,
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila "icono + texto + chevron" para listas compactas dentro de tarjetas
class JpFilaAtencion extends StatelessWidget {
  const JpFilaAtencion({
    super.key,
    required this.icono,
    required this.color,
    required this.titulo,
    this.subtitulo,
    this.onTap,
  });

  final IconData icono;
  final Color color;
  final String titulo;
  final String? subtitulo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: <Widget>[
              Icon(icono, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(titulo, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
                    if (subtitulo != null)
                      Text(subtitulo!, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                  ],
                ),
              ),
              if (onTap != null) const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
            ],
          ),
        ),
      ),
    );
  }
}
