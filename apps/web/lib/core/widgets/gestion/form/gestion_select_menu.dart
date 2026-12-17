import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_style.dart';
import 'package:flutter/material.dart';

/// Opción de desplegable con punto de color o icono opcional.
///
/// Si hay [icon] se pinta el icono (con [color] o primario); si solo hay
/// [color] se pinta un punto de ese color.
class GestionOption<T> {
  const GestionOption(this.value, this.label, {this.color, this.icon});

  final T value;
  final String label;
  final Color? color;
  final IconData? icon;
}

/// Estilo común de los menús desplegables de la app
class GestionMenuStyle {
  const GestionMenuStyle._();

  static const double itemHeight = 34;

  /// Panel blanco con borde fino y sombra suave. [width] fija el ancho.
  static MenuStyle panel({double? width, double maxHeight = 300}) {
    return MenuStyle(
      padding: const WidgetStatePropertyAll<EdgeInsets>(EdgeInsets.all(4)),
      backgroundColor: const WidgetStatePropertyAll<Color>(Colors.white),
      surfaceTintColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      elevation: const WidgetStatePropertyAll<double>(6),
      shadowColor: WidgetStatePropertyAll<Color>(AppColors.gray900.withValues(alpha: 0.25)),
      minimumSize: WidgetStatePropertyAll<Size>(Size(width ?? 160, 0)),
      maximumSize: WidgetStatePropertyAll<Size>(Size(width ?? 420, maxHeight)),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.gray200),
        ),
      ),
    );
  }

  static TextStyle itemText({required bool selected}) => TextStyle(
    fontSize: GestionFormStyle.fontSize,
    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
    color: selected ? AppColors.primary : AppColors.gray900,
  );
}

/// Punto de color o icono que acompaña a una opción
class GestionOptionLeading extends StatelessWidget {
  const GestionOptionLeading({required this.option, super.key});

  final GestionOption<Object?> option;

  @override
  Widget build(BuildContext context) {
    final IconData? icon = option.icon;
    if (icon != null) {
      return Icon(icon, size: 16, color: option.color ?? AppColors.primary);
    }
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: option.color, shape: BoxShape.circle),
    );
  }

  /// Hay algo que pintar delante del texto
  static bool has(GestionOption<Object?> o) => o.icon != null || o.color != null;
}

/// Texto de la opción elegida dentro del campo (con su punto/icono)
class GestionOptionLabel extends StatelessWidget {
  const GestionOptionLabel({required this.option, this.style = GestionFormStyle.text, super.key});

  final GestionOption<Object?> option;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (GestionOptionLeading.has(option)) ...<Widget>[
          GestionOptionLeading(option: option),
          const SizedBox(width: 8),
        ],
        Flexible(child: Text(option.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
      ],
    );
  }
}

/// Firma del campo que abre el menú: [open] indica si está desplegado
typedef GestionMenuTriggerBuilder =
    Widget Function(BuildContext context, {required bool open, required VoidCallback toggle});

/// Motor común de los desplegables sin búsqueda.
///
/// Menú anclado bajo el campo (mismo ancho por defecto), ítems compactos,
/// hover suave, check en la elegida y navegación por teclado.
class GestionSelectMenu<T> extends StatefulWidget {
  const GestionSelectMenu({
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.builder,
    this.enabled = true,
    this.matchAnchorWidth = true,
    this.menuWidth,
    super.key,
  });

  final List<GestionOption<T>> options;
  final T? selected;
  final ValueChanged<T> onSelected;
  final GestionMenuTriggerBuilder builder;
  final bool enabled;

  /// El menú mide lo mismo que el campo (necesita ancho acotado)
  final bool matchAnchorWidth;

  /// Ancho fijo del menú cuando no se ajusta al campo
  final double? menuWidth;

  @override
  State<GestionSelectMenu<T>> createState() => _GestionSelectMenuState<T>();
}

class _GestionSelectMenuState<T> extends State<GestionSelectMenu<T>> {
  final MenuController _menu = MenuController();
  bool _open = false;

  void _toggle() {
    if (!widget.enabled) {
      return;
    }
    _menu.isOpen ? _menu.close() : _menu.open();
  }

  int get _focusIndex {
    final int i = widget.options.indexWhere((GestionOption<T> o) => o.value == widget.selected);
    return i < 0 ? 0 : i;
  }

  Widget _anchor(double? width) {
    final int focus = _focusIndex;
    return MenuAnchor(
      controller: _menu,
      crossAxisUnconstrained: false,
      alignmentOffset: const Offset(0, 4),
      onOpen: () => setState(() => _open = true),
      onClose: () => setState(() => _open = false),
      style: GestionMenuStyle.panel(width: width),
      menuChildren: <Widget>[
        for (int i = 0; i < widget.options.length; i++)
          _SelectMenuItem<T>(
            option: widget.options[i],
            selected: widget.options[i].value == widget.selected,
            autofocus: i == focus,
            maxLabelWidth: width == null ? 340 : width - 64,
            onTap: () => widget.onSelected(widget.options[i].value),
          ),
      ],
      child: widget.builder(context, open: _open, toggle: _toggle),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.matchAnchorWidth) {
      return _anchor(widget.menuWidth);
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) =>
          _anchor(c.maxWidth.isFinite ? c.maxWidth : widget.menuWidth),
    );
  }
}

class _SelectMenuItem<T> extends StatelessWidget {
  const _SelectMenuItem({
    required this.option,
    required this.selected,
    required this.autofocus,
    required this.maxLabelWidth,
    required this.onTap,
  });

  final GestionOption<T> option;
  final bool selected;
  final bool autofocus;
  final double maxLabelWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MenuItemButton(
      autofocus: autofocus,
      onPressed: onTap,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll<Size>(Size(0, GestionMenuStyle.itemHeight)),
        padding: const WidgetStatePropertyAll<EdgeInsets>(EdgeInsets.symmetric(horizontal: 10)),
        shape: WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
        backgroundColor: WidgetStatePropertyAll<Color>(
          selected ? AppColors.primarySurface : Colors.transparent,
        ),
        overlayColor: const WidgetStateProperty<Color?>.fromMap(<WidgetStatesConstraint, Color?>{
          WidgetState.hovered: AppColors.gray100,
          WidgetState.focused: AppColors.gray100,
          WidgetState.any: Colors.transparent,
        }),
      ),
      leadingIcon: GestionOptionLeading.has(option) ? GestionOptionLeading(option: option) : null,
      trailingIcon: selected ? const Icon(Icons.check, size: 16, color: AppColors.primary) : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxLabelWidth > 40 ? maxLabelWidth : 40),
        child: Text(
          option.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GestionMenuStyle.itemText(selected: selected),
        ),
      ),
    );
  }
}
