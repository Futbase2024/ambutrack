import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'detalle_estado_badge.dart';
import 'detalle_info_widgets.dart';

/// Card con el estado de caducidad: fecha, días restantes y aviso
class DetalleCaducidadCard extends StatelessWidget {
  const DetalleCaducidadCard({super.key, required this.item});

  final StockVehiculoEntity item;

  @override
  Widget build(BuildContext context) {
    final _InfoCaducidad info = _InfoCaducidad(item);
    final Color color = info.color;

    return Card(
      elevation: 3,
      shadowColor: color.withValues(alpha: 0.3),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, color.withValues(alpha: 0.03)],
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const DetalleSeccionTitulo('Estado de Caducidad'),
                DetalleEstadoBadge(estadoCaducidad: item.estadoCaducidad),
              ],
            ),
            const SizedBox(height: 20),
            DetalleInfoField(
              label: 'Fecha de Caducidad',
              value: info.fechaFormateada,
              icon: Icons.calendar_today_outlined,
            ),
            const SizedBox(height: AppSizes.spacingMedium),
            DetalleInfoField(
              label: 'Días Restantes',
              value: info.diasRestantes < 0 ? 'Caducado' : '${info.diasRestantes} días',
              icon: Icons.timelapse_outlined,
            ),
            const SizedBox(height: 20),
            _AvisoEstado(color: color, icono: info.icono, texto: info.texto),
          ],
        ),
      ),
    );
  }
}

/// Recuadro con el aviso textual del estado
class _AvisoEstado extends StatelessWidget {
  const _AvisoEstado({required this.color, required this.icono, required this.texto});

  final Color color;
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSizes.paddingSmall),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
            child: Icon(icono, size: AppSizes.iconMedium, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              texto,
              style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cálculos de presentación de la caducidad de un item
class _InfoCaducidad {
  _InfoCaducidad(this.item);

  final StockVehiculoEntity item;

  String get fechaFormateada {
    final DateTime? fecha = item.fechaCaducidad;
    if (fecha == null) return 'No disponible';
    return '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
  }

  int get diasRestantes {
    if (item.fechaCaducidad == null) return 0;
    return item.fechaCaducidad!.difference(DateTime.now()).inDays;
  }

  Color get color {
    if (item.fechaCaducidad == null) return AppColors.gray700;
    final int dias = diasRestantes;
    if (dias < 0) return AppColors.emergency;
    if (dias <= 7) return AppColors.error;
    if (dias <= 30) return AppColors.warning;
    return AppColors.success;
  }

  IconData get icono {
    switch (item.estadoCaducidad ?? 'sin_caducidad') {
      case 'ok':
        return Icons.check_circle;
      case 'proximo':
        return Icons.warning_amber;
      case 'critico':
        return Icons.error;
      case 'caducado':
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }

  String get texto {
    final int dias = diasRestantes;
    if (dias < 0) {
      return 'Este producto ya ha caducado. Debe ser retirado inmediatamente.';
    } else if (dias <= 7) {
      return 'Estado crítico: Caducidad inminente. Planificar reposición urgente.';
    } else if (dias <= 30) {
      return 'Próximo a caducar. Considerar solicitar reposición pronto.';
    }
    return 'Estado correcto. Caducidad dentro del plazo normal.';
  }
}
