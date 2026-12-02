import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Forma común de las cards del detalle de checklist (borde gris, sin sombra)
RoundedRectangleBorder checklistDetalleCardShape() => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      side: const BorderSide(color: AppColors.gray200, width: 1),
    );

/// Card con información general del checklist (tipo, fecha, autor, km)
class ChecklistCabeceraCard extends StatelessWidget {
  const ChecklistCabeceraCard({super.key, required this.checklist});

  final ChecklistVehiculoEntity checklist;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: checklistDetalleCardShape(),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_iconoTipo(checklist.tipo), color: AppColors.primary, size: AppSizes.iconMedium),
                const SizedBox(width: 12),
                Text(checklist.tipo.nombre, style: AppTextStyles.title),
              ],
            ),
            const Divider(height: AppSizes.spacingLarge),
            _InfoRow(
              icon: Icons.calendar_today,
              label: 'Fecha',
              value: DateFormat('dd/MM/yyyy HH:mm').format(checklist.fechaRealizacion),
            ),
            const SizedBox(height: 12),
            _InfoRow(icon: Icons.person, label: 'Realizado por', value: checklist.realizadoPorNombre),
            const SizedBox(height: 12),
            _InfoRow(
              icon: Icons.speed,
              label: 'Kilometraje',
              value: '${checklist.kilometraje.toStringAsFixed(0)} km',
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconoTipo(TipoChecklist tipo) {
    switch (tipo) {
      case TipoChecklist.preServicio:
        return Icons.play_circle_outline;
      case TipoChecklist.postServicio:
        return Icons.stop_circle_outlined;
      case TipoChecklist.mensual:
        return Icons.calendar_month;
    }
  }
}

/// Fila de información (icono + etiqueta + valor alineado a la derecha)
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.gray500),
        const SizedBox(width: 12),
        Text('$label:', style: AppTextStyles.bodySmall),
        const SizedBox(width: AppSizes.spacingSmall),
        Expanded(
          child: Text(
            value,
            style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
