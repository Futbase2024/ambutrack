import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../tarjetas/app_tarjeta.dart';

/// Escala tipográfica de los diseños Stitch de las jefaturas (tokens de DESIGN.md)
class JefaturaTexto {
  const JefaturaTexto._();

  static const List<FontFeature> _tabulares = <FontFeature>[FontFeature.tabularFigures()];

  /// headline-lg: cifras de indicadores y títulos de pestaña
  static const TextStyle headlineLg = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.3,
    color: AppColors.onSurface,
    fontFeatures: _tabulares,
  );

  /// headline-md: títulos de sección
  static const TextStyle headlineMd = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.2,
    color: AppColors.onSurface,
  );

  /// label-lg: nombre principal de una fila
  static const TextStyle labelLg = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.25,
    color: AppColors.onSurface,
  );

  /// label-md: texto de fila y botones
  static const TextStyle labelMd = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: AppColors.onSurface,
    fontFeatures: _tabulares,
  );

  /// label-sm: metadatos (fechas, contadores)
  static const TextStyle labelSm = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.35,
    letterSpacing: 0.1,
    color: AppColors.onSurfaceMuted,
    fontFeatures: _tabulares,
  );

  /// mono-md: matrículas e identificadores técnicos (cifras tabulares)
  static const TextStyle monoMd = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 0.4,
    color: AppColors.onSurface,
    fontFeatures: _tabulares,
  );
}

/// Sección Stitch: título fuera de la tarjeta (con texto o acción a la derecha) y tarjeta debajo
class JefaturaBloque extends StatelessWidget {
  const JefaturaBloque({
    super.key,
    required this.titulo,
    required this.child,
    this.detalle,
    this.colorDetalle,
    this.accion,
  });

  final String titulo;
  final Widget child;

  /// Texto pequeño a la derecha del título ("Próx. 30 días")
  final String? detalle;
  final Color? colorDetalle;

  /// Acción a la derecha del título (sustituye a [detalle])
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final String? d = detalle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(titulo, style: JefaturaTexto.headlineMd)),
            if (accion != null)
              accion!
            else if (d != null)
              Text(d, style: JefaturaTexto.labelSm.copyWith(color: colorDetalle ?? AppColors.onSurfaceMuted)),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

/// Tarjeta con filas separadas por divisores (sin padding propio: cada fila lleva el suyo)
class JefaturaListaTarjeta extends StatelessWidget {
  const JefaturaListaTarjeta({super.key, required this.filas, this.colorBorde});

  final List<Widget> filas;

  /// Borde de color (p. ej. rojo al 40 % para lo urgente)
  final Color? colorBorde;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      padding: EdgeInsets.zero,
      colorBorde: colorBorde,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < filas.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 1, color: AppColors.outline),
            filas[i],
          ],
        ],
      ),
    );
  }
}

/// Fila "etiqueta ······ valor" de una tarjeta de datos
class JefaturaFilaDato extends StatelessWidget {
  const JefaturaFilaDato({super.key, required this.etiqueta, required this.valor, this.estiloValor});

  final String etiqueta;
  final String valor;
  final TextStyle? estiloValor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(etiqueta, style: JefaturaTexto.labelMd.copyWith(color: AppColors.onSurfaceMuted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(valor, textAlign: TextAlign.right, style: estiloValor ?? JefaturaTexto.labelMd),
          ),
        ],
      ),
    );
  }
}

/// Indicador numérico de la rejilla 2×2 del Inicio
class JefaturaIndicador extends StatelessWidget {
  const JefaturaIndicador({
    super.key,
    required this.valor,
    required this.etiqueta,
    required this.color,
    this.resaltado = false,
    this.bordeNeutro = false,
    this.onTap,
  });

  final int valor;
  final String etiqueta;

  /// Color de la cifra y del borde
  final Color color;

  /// Fondo tintado (p. ej. "De baja" con unidades)
  final bool resaltado;

  /// Borde gris en lugar del color
  final bool bordeNeutro;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radio = BorderRadius.circular(12);
    return Material(
      color: resaltado ? color.withValues(alpha: 0.1) : AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: radio,
        side: BorderSide(color: bordeNeutro ? AppColors.outline : color.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('$valor', style: JefaturaTexto.headlineLg.copyWith(color: color)),
              const SizedBox(height: 4),
              Text(etiqueta, maxLines: 1, overflow: TextOverflow.ellipsis, style: JefaturaTexto.labelMd),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icono cuadrado con fondo tintado (inicio de las filas)
class JefaturaIconoTintado extends StatelessWidget {
  const JefaturaIconoTintado({super.key, required this.icono, required this.color, this.tamano = 40});

  final IconData icono;
  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
      child: Icon(icono, size: tamano * 0.5, color: color),
    );
  }
}

/// Botón secundario de cabecera (borde gris, icono primario y texto): "Planificar", "Fichajes"…
class JefaturaBotonCabecera extends StatelessWidget {
  const JefaturaBotonCabecera({super.key, required this.icono, required this.texto, required this.onPressed});

  final IconData icono;
  final String texto;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icono, size: 18, color: AppColors.primary),
      label: Text(texto, style: JefaturaTexto.labelMd),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}

/// Botón ancho con borde gris ("Ver detalle")
class JefaturaBotonSecundario extends StatelessWidget {
  const JefaturaBotonSecundario({super.key, required this.texto, required this.onPressed, this.icono});

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final IconData? i = icono;
    final ButtonStyle estilo = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.onSurface,
      side: const BorderSide(color: AppColors.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: JefaturaTexto.labelLg,
    );
    if (i == null) {
      return OutlinedButton(onPressed: onPressed, style: estilo, child: Text(texto));
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: estilo,
      icon: Icon(i, size: 20, color: AppColors.primary),
      label: Text(texto),
    );
  }
}

/// Mensaje "todo en orden" con check verde, dentro de una tarjeta
class JefaturaTodoEnOrden extends StatelessWidget {
  const JefaturaTodoEnOrden(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      child: Row(
        children: <Widget>[
          const Icon(Icons.check_circle_rounded, size: 20, color: AppColors.success),
          const SizedBox(width: 8),
          Expanded(
            child: Text(texto, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
          ),
        ],
      ),
    );
  }
}

/// [JefaturaBloque] con el contenido dentro de una tarjeta blanca con padding
class JefaturaBloqueTarjeta extends StatelessWidget {
  const JefaturaBloqueTarjeta({super.key, required this.titulo, required this.child, this.accion});

  final String titulo;
  final Widget child;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return JefaturaBloque(
      titulo: titulo,
      accion: accion,
      child: AppTarjeta(child: child),
    );
  }
}
