import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'jefatura_stitch.dart';

/// Fila horizontal de chips de filtro (Stitch): el activo en azul relleno, el resto blanco con borde
class JefaturaChipsFiltro<T> extends StatelessWidget {
  const JefaturaChipsFiltro({
    super.key,
    required this.opciones,
    required this.seleccionado,
    required this.etiqueta,
    required this.onSeleccionar,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 12),
  });

  final List<T> opciones;
  final T seleccionado;
  final String Function(T opcion) etiqueta;
  final ValueChanged<T> onSeleccionar;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: <Widget>[
          for (final T o in opciones)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _Chip(texto: etiqueta(o), activo: o == seleccionado, onTap: () => onSeleccionar(o)),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.texto, required this.activo, required this.onTap});

  final String texto;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: activo ? AppColors.primary : AppColors.surfaceCard,
      shape: StadiumBorder(side: BorderSide(color: activo ? AppColors.primary : AppColors.outline)),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              widthFactor: 1,
              child: Text(
                texto,
                style: JefaturaTexto.labelMd.copyWith(color: activo ? Colors.white : AppColors.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
