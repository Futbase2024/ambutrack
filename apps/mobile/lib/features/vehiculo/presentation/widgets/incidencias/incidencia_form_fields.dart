import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Decoración común de los campos del formulario de incidencia.
InputDecoration incidenciaInputDecoration({String? hintText, String? suffixText, String? counterText}) {
  OutlineInputBorder borde(Color color, {double width = 1}) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hintText,
    suffixText: suffixText,
    counterText: counterText,
    border: borde(AppColors.gray300),
    enabledBorder: borde(AppColors.gray300),
    focusedBorder: borde(AppColors.primary, width: 2),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.all(AppSizes.paddingMedium),
  );
}

/// Etiqueta de campo con asterisco opcional de obligatorio.
class IncidenciaFieldLabel extends StatelessWidget {
  const IncidenciaFieldLabel(this.label, {super.key, this.required = false});

  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final TextStyle estilo = AppTextStyles.bodySmall.copyWith(color: AppColors.gray700, fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacingSmall),
      child: Row(
        children: [
          Text(label, style: estilo),
          if (required) ...[
            const SizedBox(width: 4),
            Text('*', style: estilo.copyWith(color: AppColors.error)),
          ],
        ],
      ),
    );
  }
}

/// Desplegable de tipo de incidencia (8 opciones fijas).
class TipoIncidenciaDropdown extends StatelessWidget {
  const TipoIncidenciaDropdown({super.key, required this.seleccionado, required this.onChanged});

  final TipoIncidencia? seleccionado;
  final ValueChanged<TipoIncidencia?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<TipoIncidencia>(
      initialValue: seleccionado,
      isExpanded: true,
      decoration: incidenciaInputDecoration(hintText: 'Seleccionar tipo...'),
      items: TipoIncidencia.values
          .map((tipo) => DropdownMenuItem(value: tipo, child: Text(tipoIncidenciaLabel(tipo))))
          .toList(),
      onChanged: onChanged,
    );
  }
}

/// Selector de prioridad en rejilla de 4 botones.
class PrioridadSelector extends StatelessWidget {
  const PrioridadSelector({super.key, required this.seleccionada, required this.onChanged, this.enabled = true});

  final PrioridadIncidencia seleccionada;
  final ValueChanged<PrioridadIncidencia> onChanged;
  final bool enabled;

  static const List<(PrioridadIncidencia, String, Color)> _opciones = <(PrioridadIncidencia, String, Color)>[
    (PrioridadIncidencia.baja, 'Baja', AppColors.info),
    (PrioridadIncidencia.media, 'Media', AppColors.warning),
    (PrioridadIncidencia.alta, 'Alta', AppColors.highPriority),
    (PrioridadIncidencia.critica, 'Crítica', AppColors.error),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      crossAxisSpacing: AppSizes.spacingSmall,
      mainAxisSpacing: AppSizes.spacingSmall,
      childAspectRatio: 1.5,
      children: [
        for (final (PrioridadIncidencia prioridad, String label, Color color) in _opciones)
          _PrioridadButton(
            label: label,
            color: color,
            isSelected: seleccionada == prioridad,
            onTap: enabled ? () => onChanged(prioridad) : null,
          ),
      ],
    );
  }
}

class _PrioridadButton extends StatelessWidget {
  const _PrioridadButton({required this.label, required this.color, required this.isSelected, this.onTap});

  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Prioridad $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            border: Border.all(color: isSelected ? color : AppColors.gray300, width: isSelected ? 2 : 1),
          ),
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.gray700,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta con la matrícula del vehículo asignado.
class VehiculoAsignadoCard extends StatelessWidget {
  const VehiculoAsignadoCard({super.key, required this.matricula});

  final String matricula;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.directions_car, color: AppColors.primary, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Vehículo Asignado', style: AppTextStyles.caption),
                const SizedBox(height: 2),
                Text(matricula, style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Etiqueta legible de cada tipo de incidencia.
String tipoIncidenciaLabel(TipoIncidencia tipo) {
  switch (tipo) {
    case TipoIncidencia.mecanica:
      return 'Mecánica';
    case TipoIncidencia.electrica:
      return 'Eléctrica';
    case TipoIncidencia.carroceria:
      return 'Carrocería';
    case TipoIncidencia.neumaticos:
      return 'Neumáticos';
    case TipoIncidencia.limpieza:
      return 'Limpieza';
    case TipoIncidencia.equipamiento:
      return 'Equipamiento';
    case TipoIncidencia.documentacion:
      return 'Documentación';
    case TipoIncidencia.otra:
      return 'Otra';
  }
}
