import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/forms/app_labeled_field.dart';

/// Campo de solo lectura que abre un selector (fecha u hora) al tocarlo
class SelectorCampo extends StatelessWidget {
  const SelectorCampo({
    super.key,
    required this.label,
    required this.valor,
    required this.icono,
    required this.onTap,
    this.placeholder = 'dd/mm/aaaa',
  });

  final String label;
  final String? valor;
  final IconData icono;
  final VoidCallback? onTap;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final String? v = valor;
    return AppLabeledField(
      label: label,
      child: Material(
        color: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.outline),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    v ?? placeholder,
                    style: AppTextStyles.body.copyWith(
                      color: v == null ? AppColors.onSurfaceMuted : AppColors.onSurface,
                      fontWeight: FontWeight.w400,
                      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Icon(icono, size: 18, color: AppColors.onSurfaceMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Duración de la ausencia: día completo u horario parcial
class DuracionSelector extends StatelessWidget {
  const DuracionSelector({super.key, required this.parcial, required this.onChanged, this.enabled = true});

  final bool parcial;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _OpcionDuracion(
            texto: 'Día completo',
            seleccionada: !parcial,
            onTap: enabled ? () => onChanged(false) : null,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _OpcionDuracion(
            texto: 'Horario parcial',
            seleccionada: parcial,
            onTap: enabled ? () => onChanged(true) : null,
          ),
        ),
      ],
    );
  }
}

class _OpcionDuracion extends StatelessWidget {
  const _OpcionDuracion({required this.texto, required this.seleccionada, required this.onTap});

  final String texto;
  final bool seleccionada;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: seleccionada,
      button: true,
      child: Material(
        color: seleccionada ? AppColors.primarySoft : AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: seleccionada ? AppColors.primary : AppColors.outline, width: seleccionada ? 2 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                texto,
                style: AppTextStyles.bodySmall.copyWith(
                  color: seleccionada ? AppColors.primary : AppColors.onSurface,
                  fontWeight: seleccionada ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
