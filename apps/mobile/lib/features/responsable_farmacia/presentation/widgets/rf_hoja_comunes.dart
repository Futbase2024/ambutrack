import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Contenedor de las hojas de almacén: zona segura inferior, margen sobre el teclado y scroll opcional
class RfHojaContenedor extends StatelessWidget {
  const RfHojaContenedor({super.key, required this.children, this.scroll = false});

  final List<Widget> children;

  /// true para envolver el contenido en un [SingleChildScrollView]
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final Widget columna = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: scroll ? SingleChildScrollView(child: columna) : columna,
      ),
    );
  }
}

/// Título y subtítulo de una hoja de almacén
class RfHojaCabecera extends StatelessWidget {
  const RfHojaCabecera({super.key, required this.titulo, required this.subtitulo, this.separacion = 0});

  final String titulo;
  final String subtitulo;

  /// Espacio entre título y subtítulo
  final double separacion;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(titulo, style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
        if (separacion > 0) SizedBox(height: separacion),
        Text(subtitulo, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
      ],
    );
  }
}

/// Campo numérico de unidades (solo dígitos)
class RfCantidadField extends StatelessWidget {
  const RfCantidadField({
    super.key,
    required this.controller,
    required this.enabled,
    required this.label,
    required this.onChanged,
    this.helperText,
    this.textInputAction,
  });

  final TextEditingController controller;
  final bool enabled;
  final String label;
  final String? helperText;
  final TextInputAction? textInputAction;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
      textInputAction: textInputAction,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label, helperText: helperText, border: const OutlineInputBorder()),
    );
  }
}

/// Motivo obligatorio cuando no se usa el lote que antes caduca (FEFO)
class RfMotivoNoFefoField extends StatelessWidget {
  const RfMotivoNoFefoField({
    super.key,
    required this.controller,
    required this.enabled,
    required this.onChanged,
    this.helperText,
    this.textInputAction,
  });

  final TextEditingController controller;
  final bool enabled;
  final String? helperText;
  final TextInputAction? textInputAction;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      textInputAction: textInputAction,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: 'Motivo para no usar el lote que antes caduca',
        helperText: helperText,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

/// Botones Cancelar / acción principal de una hoja de almacén
class RfHojaBotones extends StatelessWidget {
  const RfHojaBotones({
    super.key,
    required this.ocupado,
    required this.etiqueta,
    required this.onConfirmar,
    this.icono = Icons.local_shipping_outlined,
    this.altoMinimo,
  });

  final bool ocupado;
  final String etiqueta;
  final IconData icono;

  /// null deshabilita el botón principal
  final VoidCallback? onConfirmar;

  /// Alto mínimo de ambos botones (null: el del tema)
  final double? altoMinimo;

  @override
  Widget build(BuildContext context) {
    final Size? minimo = altoMinimo == null ? null : Size(0, altoMinimo!);
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton(
            onPressed: ocupado ? null : () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(minimumSize: minimo),
            child: const Text('Cancelar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: ocupado ? null : onConfirmar,
            icon: Icon(icono),
            label: Text(etiqueta),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary, minimumSize: minimo),
          ),
        ),
      ],
    );
  }
}
