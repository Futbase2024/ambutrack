import 'package:ambutrack_web/core/widgets/dropdowns/app_dropdown_style.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_select_menu.dart';
import 'package:flutter/material.dart';

/// Desplegable con etiqueta flotante e icono (listas cortas, ≤ 10 opciones).
///
/// Usa el mismo menú que `GestionDropdownField` (anclado bajo el campo,
/// ítems compactos, check en la elegida). Para formularios de gestión
/// usa `GestionDropdownField` directamente.
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.label,
    this.hint,
    this.prefixIcon,
    this.enabled = true,
    this.width,
    this.clearable = true,
  });

  final T? value;
  final List<AppDropdownItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? label;
  final String? hint;
  final IconData? prefixIcon;
  final bool enabled;
  final double? width;
  final bool clearable;

  @override
  Widget build(BuildContext context) {
    final bool active = enabled && onChanged != null;
    final List<GestionOption<T>> options = <GestionOption<T>>[
      for (final AppDropdownItem<T> i in items) GestionOption<T>(i.value, i.label, icon: i.icon, color: i.iconColor),
    ];
    GestionOption<T>? sel;
    for (final GestionOption<T> o in options) {
      if (o.value == value) {
        sel = o;
      }
    }
    final GestionOption<T>? selected = sel;

    final Widget field = GestionSelectMenu<T>(
      options: options,
      selected: value,
      enabled: active,
      onSelected: (T v) => onChanged?.call(v),
      builder: (BuildContext context, {required bool open, required VoidCallback toggle}) => InkWell(
        onTap: active ? toggle : null,
        borderRadius: BorderRadius.circular(8),
        hoverColor: Colors.transparent,
        child: InputDecorator(
          isEmpty: selected == null,
          isFocused: open,
          decoration: AppDropdownStyle.decoration(
            enabled: active,
            label: label,
            hint: hint,
            prefixIcon: prefixIcon,
            suffix: AppDropdownSuffix(
              open: open,
              enabled: active,
              onClear: clearable && selected != null && active ? () => onChanged?.call(null) : null,
            ),
          ),
          child: selected == null
              ? const SizedBox.shrink()
              : GestionOptionLabel(
                  // Con icono a la izquierda del campo no se repite el de la opción
                  option: prefixIcon == null ? selected : GestionOption<T>(selected.value, selected.label),
                  style: AppDropdownStyle.value,
                ),
        ),
      ),
    );

    return width == null ? field : SizedBox(width: width, child: field);
  }
}

/// Item para el dropdown personalizado
class AppDropdownItem<T> {
  const AppDropdownItem({
    required this.value,
    required this.label,
    this.icon,
    this.iconColor,
  });

  final T value;
  final String label;
  final IconData? icon;
  final Color? iconColor;
}
