import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_style.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_select_menu.dart';
import 'package:flutter/material.dart';

/// Desplegable compacto para listas cortas (≤ 10 opciones).
///
/// Menú anclado bajo el campo, con su mismo ancho, ítems compactos,
/// hover suave y check en la opción elegida. Navegable con teclado
/// (Intro/Espacio abre, flechas recorren, Esc cierra).
class GestionDropdownField<T> extends FormField<T> {
  GestionDropdownField({
    required T? value,
    required List<GestionOption<T>> options,
    required ValueChanged<T?> onChanged,
    String hint = 'Seleccionar…',
    bool required = false,
    bool enabled = true,
    super.key,
  }) : super(
         initialValue: value,
         validator: (T? v) => required && v == null ? 'Campo obligatorio' : null,
         builder: (FormFieldState<T> state) => _DropdownBody<T>(
           state: state,
           value: value,
           options: options,
           hint: hint,
           enabled: enabled,
           onChanged: onChanged,
         ),
       );
}

class _DropdownBody<T> extends StatefulWidget {
  const _DropdownBody({
    required this.state,
    required this.value,
    required this.options,
    required this.hint,
    required this.enabled,
    required this.onChanged,
  });

  final FormFieldState<T> state;

  /// Valor que marca el formulario padre (para sincronizar cambios externos)
  final T? value;
  final List<GestionOption<T>> options;
  final String hint;
  final bool enabled;
  final ValueChanged<T?> onChanged;

  @override
  State<_DropdownBody<T>> createState() => _DropdownBodyState<T>();
}

class _DropdownBodyState<T> extends State<_DropdownBody<T>> {
  GestionOption<T>? get _selected {
    for (final GestionOption<T> o in widget.options) {
      if (o.value == widget.state.value) {
        return o;
      }
    }
    return null;
  }

  void _select(T value) {
    widget.state.didChange(value);
    widget.onChanged(value);
  }

  @override
  void didUpdateWidget(covariant _DropdownBody<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != widget.state.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.state.didChange(widget.value);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final GestionOption<T>? sel = _selected;
    return GestionSelectMenu<T>(
      options: widget.options,
      selected: widget.state.value,
      onSelected: _select,
      enabled: widget.enabled,
      builder: (BuildContext context, {required bool open, required VoidCallback toggle}) => InkWell(
        onTap: widget.enabled ? toggle : null,
        borderRadius: BorderRadius.circular(6),
        hoverColor: Colors.transparent,
        child: InputDecorator(
          isEmpty: sel == null,
          isFocused: open,
          decoration: GestionFormStyle.decoration(
            hint: widget.hint,
            enabled: widget.enabled,
            suffix: GestionChevron(open: open),
          ).copyWith(errorText: widget.state.errorText),
          child: sel == null ? const SizedBox.shrink() : GestionOptionLabel(option: sel),
        ),
      ),
    );
  }
}

/// Flecha del desplegable: gira y se pinta en primario al abrir
class GestionChevron extends StatelessWidget {
  const GestionChevron({required this.open, this.size = 18, this.enabled = true, super.key});

  final bool open;
  final double size;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedRotation(
      turns: open ? 0.5 : 0,
      duration: const Duration(milliseconds: 150),
      child: Icon(
        Icons.expand_more,
        size: size,
        color: !enabled
            ? AppColors.gray400
            : open
            ? AppColors.primary
            : AppColors.gray500,
      ),
    );
  }
}
