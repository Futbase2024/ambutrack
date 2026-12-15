import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/modo/selector_modo.dart';

const List<FontFeature> _tabulares = <FontFeature>[FontFeature.tabularFigures()];

/// Cabecera fija de las pestañas de jefatura: título grande, contador y chip de modo
class JpCabeceraPestana extends StatelessWidget {
  const JpCabeceraPestana({
    super.key,
    required this.titulo,
    this.contador,
    this.colorContador,
    this.accion,
    this.inferior,
  });

  final String titulo;

  /// Texto a la derecha del título (p. ej. "7 pendientes")
  final String? contador;
  final Color? colorContador;

  /// Contenido bajo el título (segmentos, buscador, tira de días...)
  final Widget? inferior;

  /// Control a la derecha del título (p. ej. selector Día/Semana)
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final String? c = contador;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Align(alignment: Alignment.centerLeft, child: SelectorModoChip()),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      titulo,
                      style: AppTextStyles.display.copyWith(color: AppColors.onSurface, fontSize: 26),
                    ),
                  ),
                  if (c != null)
                    Text(
                      c,
                      style: AppTextStyles.caption.copyWith(
                        color: colorContador ?? AppColors.onSurfaceMuted,
                        fontFeatures: _tabulares,
                      ),
                    ),
                  if (accion != null) ...<Widget>[const SizedBox(width: 8), accion!],
                ],
              ),
              if (inferior != null) ...<Widget>[const SizedBox(height: 12), inferior!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Título de sección con texto opcional a la derecha
class JpSeccionTitulo extends StatelessWidget {
  const JpSeccionTitulo(this.texto, {super.key, this.detalle, this.colorDetalle});

  final String texto;
  final String? detalle;
  final Color? colorDetalle;

  @override
  Widget build(BuildContext context) {
    final String? d = detalle;
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(texto, style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
          ),
          if (d != null)
            Text(
              d,
              style: AppTextStyles.caption.copyWith(
                color: colorDetalle ?? AppColors.onSurfaceMuted,
                fontWeight: FontWeight.w600,
                fontFeatures: _tabulares,
              ),
            ),
        ],
      ),
    );
  }
}

/// Caja gris con datos clave dentro de una tarjeta
class JpCajaDatos extends StatelessWidget {
  const JpCajaDatos({super.key, required this.child, this.fondo = AppColors.surfaceSubtle});

  final Widget child;
  final Color fondo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(8)),
      child: child,
    );
  }
}

/// Etiqueta pequeña + valor (columnas de [JpCajaDatos])
class JpDato extends StatelessWidget {
  const JpDato({super.key, required this.etiqueta, required this.valor, this.colorValor = AppColors.onSurface});

  final String etiqueta;
  final String valor;
  final Color colorValor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(etiqueta, style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
        Text(
          valor,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySmall.copyWith(
            color: colorValor,
            fontWeight: FontWeight.w600,
            fontFeatures: _tabulares,
          ),
        ),
      ],
    );
  }
}

/// Opción de [JpSegmentos]
class JpSegmento<T> {
  const JpSegmento(this.valor, this.etiqueta);

  final T valor;
  final String etiqueta;
}

/// Control segmentado tipo pastilla (fondo gris, opción activa en blanco)
class JpSegmentos<T> extends StatelessWidget {
  const JpSegmentos({
    super.key,
    required this.opciones,
    required this.seleccionado,
    required this.onCambiar,
    this.expandir = true,
  });

  final List<JpSegmento<T>> opciones;
  final T seleccionado;
  final ValueChanged<T> onCambiar;

  /// true = ocupa todo el ancho repartido; false = se ajusta al texto
  final bool expandir;

  @override
  Widget build(BuildContext context) {
    final List<Widget> botones = <Widget>[
      for (final JpSegmento<T> o in opciones)
        _SegmentoBoton(etiqueta: o.etiqueta, activo: o.valor == seleccionado, onTap: () => onCambiar(o.valor)),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: expandir ? MainAxisSize.max : MainAxisSize.min,
        children: <Widget>[for (final Widget b in botones) expandir ? Expanded(child: b) : b],
      ),
    );
  }
}

class _SegmentoBoton extends StatelessWidget {
  const _SegmentoBoton({required this.etiqueta, required this.activo, required this.onTap});

  final String etiqueta;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: activo,
      button: true,
      child: Material(
        color: activo ? AppColors.surfaceCard : Colors.transparent,
        elevation: activo ? 1 : 0,
        shadowColor: AppColors.onSurface.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: activo ? AppColors.primary : AppColors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
