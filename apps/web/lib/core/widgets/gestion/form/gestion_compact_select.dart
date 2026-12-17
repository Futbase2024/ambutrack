import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_dropdown_field.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_select_menu.dart';
import 'package:flutter/material.dart';

/// Selector compacto para barras de filtros, cabeceras y paginación.
///
/// Caja de [height] px con el valor elegido y flecha; al pulsar abre el
/// mismo menú que [GestionDropdownField]. Sin [width] se ajusta al texto.
class GestionCompactSelect<T> extends StatelessWidget {
  const GestionCompactSelect({
    required this.value,
    required this.options,
    required this.onChanged,
    this.width,
    this.height = 32,
    this.fontSize = 13,
    this.bordered = true,
    this.enabled = true,
    super.key,
  });

  final T? value;
  final List<GestionOption<T>> options;
  final ValueChanged<T> onChanged;
  final double? width;
  final double height;
  final double fontSize;

  /// Sin borde: solo texto + flecha (p. ej. "Filas: 25 ▾")
  final bool bordered;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    GestionOption<T>? sel;
    for (final GestionOption<T> o in options) {
      if (o.value == value) {
        sel = o;
      }
    }
    final GestionOption<T>? selected = sel;
    final TextStyle style = TextStyle(fontSize: fontSize, color: AppColors.gray900);

    return GestionSelectMenu<T>(
      options: options,
      selected: value,
      onSelected: onChanged,
      enabled: enabled,
      matchAnchorWidth: false,
      menuWidth: width,
      builder: (BuildContext context, {required bool open, required VoidCallback toggle}) => InkWell(
        onTap: enabled ? toggle : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: width,
          height: height,
          padding: EdgeInsets.symmetric(horizontal: bordered ? 10 : 4),
          decoration: BoxDecoration(
            color: bordered ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: bordered
                ? Border.all(color: open ? AppColors.primary : AppColors.gray300, width: open ? 1.5 : 1)
                : null,
          ),
          child: Row(
            mainAxisSize: width == null ? MainAxisSize.min : MainAxisSize.max,
            children: <Widget>[
              // Sin ancho fijo el Row no está acotado: nada de Flexible aquí
              if (width == null) ...<Widget>[
                if (selected != null && GestionOptionLeading.has(selected)) ...<Widget>[
                  GestionOptionLeading(option: selected),
                  const SizedBox(width: 6),
                ],
                Text(selected?.label ?? '', maxLines: 1, style: style),
              ] else
                Expanded(
                  child: selected == null
                      ? const SizedBox.shrink()
                      : GestionOptionLabel(option: selected, style: style),
                ),
              const SizedBox(width: 4),
              GestionChevron(open: open, size: fontSize + 3, enabled: enabled),
            ],
          ),
        ),
      ),
    );
  }
}
