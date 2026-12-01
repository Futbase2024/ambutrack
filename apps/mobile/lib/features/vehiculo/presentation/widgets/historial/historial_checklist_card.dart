import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../common/vehiculo_card_styles.dart';

/// Tarjeta de un checklist del historial (abre el detalle al pulsar).
class HistorialChecklistCard extends StatelessWidget {
  const HistorialChecklistCard({super.key, required this.checklist});

  final ChecklistVehiculoEntity checklist;

  @override
  Widget build(BuildContext context) {
    final Color color = _colorTipo(checklist.tipo);
    final TextStyle estiloDato = AppTextStyles.bodySmall.copyWith(color: AppColors.gray700);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: VehiculoCardStyles.tarjeta(borde: color),
      child: InkWell(
        onTap: () => context.push('/checklist-ambulancia/${checklist.id}'),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.paddingMedium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _TipoBadge(texto: checklist.tipo.nombre, color: color),
                  const Spacer(),
                  checklist.checklistCompleto
                      ? const Icon(Icons.check_circle, color: AppColors.success, size: 20)
                      : const Icon(Icons.warning_amber, color: AppColors.warning, size: 20),
                ],
              ),
              const SizedBox(height: 12),
              _FilaDato(
                icono: Icons.calendar_today,
                child: Text(VehiculoCardStyles.fechaHora(checklist.fechaRealizacion), style: estiloDato),
              ),
              const SizedBox(height: AppSizes.spacingSmall),
              _FilaDato(
                icono: Icons.person,
                child: Text(checklist.realizadoPorNombre, style: estiloDato, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              _Estadisticas(checklist: checklist),
            ],
          ),
        ),
      ),
    );
  }

  Color _colorTipo(TipoChecklist tipo) {
    switch (tipo) {
      case TipoChecklist.mensual:
        return AppColors.primary;
      case TipoChecklist.preServicio:
        return AppColors.success;
      case TipoChecklist.postServicio:
        return AppColors.warning;
    }
  }
}

/// Badge del tipo de checklist ajustado al ancho del texto.
class _TipoBadge extends StatelessWidget {
  const _TipoBadge({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingSmall, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          ),
          child: Text(texto, style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

class _FilaDato extends StatelessWidget {
  const _FilaDato({required this.icono, required this.child});

  final IconData icono;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, size: 16, color: AppColors.gray600),
        const SizedBox(width: AppSizes.spacingSmall),
        Expanded(child: child),
      ],
    );
  }
}

class _Estadisticas extends StatelessWidget {
  const _Estadisticas({required this.checklist});

  final ChecklistVehiculoEntity checklist;

  @override
  Widget build(BuildContext context) {
    final double porcentaje = checklist.porcentajeCompleto;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _StatItem(
          icon: Icons.check_circle_outline,
          label: 'Presentes',
          value: '${checklist.itemsPresentes}',
          color: AppColors.success,
        ),
        _StatItem(
          icon: Icons.cancel_outlined,
          label: 'Ausentes',
          value: '${checklist.itemsAusentes}',
          color: AppColors.error,
        ),
        _StatItem(
          icon: Icons.percent,
          label: 'Completado',
          value: '${porcentaje.toStringAsFixed(0)}%',
          color: porcentaje == 100 ? AppColors.success : AppColors.warning,
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.icon, required this.label, required this.value, required this.color});

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 4),
        Text(value, style: AppTextStyles.subtitle.copyWith(color: color, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.overline.copyWith(fontWeight: FontWeight.w400)),
      ],
    );
  }
}
