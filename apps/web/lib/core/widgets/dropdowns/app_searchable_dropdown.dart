import 'package:ambutrack_web/core/widgets/dropdowns/app_dropdown_style.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_search_field.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_select_menu.dart';
import 'package:flutter/material.dart';

/// Desplegable con búsqueda, etiqueta flotante e icono (listas > 10 opciones).
///
/// Usa el mismo menú que `GestionSearchField` (buscador arriba y lista
/// filtrada debajo). Para formularios de gestión usa `GestionSearchField`.
class AppSearchableDropdown<T extends Object> extends StatefulWidget {
  const AppSearchableDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.label,
    this.hint,
    this.prefixIcon,
    this.enabled = true,
    this.width,
    this.displayStringForOption,
    this.searchHint = 'Buscar...',
    this.allowClear = true,
  });

  final T? value;
  final List<AppSearchableDropdownItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? label;
  final String? hint;
  final IconData? prefixIcon;
  final bool enabled;
  final double? width;
  final String Function(T)? displayStringForOption;
  final String searchHint;
  final bool allowClear;

  @override
  State<AppSearchableDropdown<T>> createState() => _AppSearchableDropdownState<T>();
}

class _AppSearchableDropdownState<T extends Object> extends State<AppSearchableDropdown<T>> {
  final MenuController _menu = MenuController();
  final TextEditingController _query = TextEditingController();
  bool _open = false;

  bool get _active => widget.enabled && widget.onChanged != null;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<GestionOption<T>> get _options => <GestionOption<T>>[
    for (final AppSearchableDropdownItem<T> i in widget.items)
      GestionOption<T>(i.value, i.label, icon: i.icon, color: i.iconColor),
  ];

  String? get _selectedLabel {
    final T? v = widget.value;
    if (v == null) {
      return null;
    }
    if (widget.displayStringForOption != null) {
      return widget.displayStringForOption!(v);
    }
    for (final AppSearchableDropdownItem<T> i in widget.items) {
      if (i.value == v) {
        return i.label;
      }
    }
    return null;
  }

  void _toggle() {
    if (!_active) {
      return;
    }
    _query.clear();
    _menu.isOpen ? _menu.close() : _menu.open();
  }

  void _select(T? value) {
    _menu.close();
    widget.onChanged?.call(value);
  }

  Widget _anchor(double width) {
    final String? label = _selectedLabel;
    return MenuAnchor(
      controller: _menu,
      crossAxisUnconstrained: false,
      alignmentOffset: const Offset(0, 4),
      onOpen: () => setState(() => _open = true),
      onClose: () => setState(() => _open = false),
      style: GestionMenuStyle.panel(width: width, maxHeight: 340),
      menuChildren: <Widget>[
        GestionSearchMenu<T>(
          width: width - 8,
          query: _query,
          options: _options,
          selected: widget.value,
          searchHint: widget.searchHint,
          onSelect: _select,
        ),
      ],
      child: InkWell(
        onTap: _active ? _toggle : null,
        borderRadius: BorderRadius.circular(8),
        hoverColor: Colors.transparent,
        child: InputDecorator(
          isEmpty: label == null,
          isFocused: _open,
          decoration: AppDropdownStyle.decoration(
            enabled: _active,
            label: widget.label,
            hint: widget.hint ?? widget.searchHint,
            prefixIcon: widget.prefixIcon,
            suffix: AppDropdownSuffix(
              open: _open,
              enabled: _active,
              icon: Icons.unfold_more,
              onClear: widget.allowClear && label != null && _active ? () => _select(null) : null,
            ),
          ),
          child: Text(label ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppDropdownStyle.value),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.width != null) {
      return SizedBox(width: widget.width, child: _anchor(widget.width!));
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) => _anchor(c.maxWidth.isFinite ? c.maxWidth : 320),
    );
  }
}

/// Item para el dropdown con búsqueda
class AppSearchableDropdownItem<T> {
  const AppSearchableDropdownItem({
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
