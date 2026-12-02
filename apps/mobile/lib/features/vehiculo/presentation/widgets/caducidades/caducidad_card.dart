import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../common/vehiculo_card_styles.dart';

/// Tarjeta de un item de stock con fecha de caducidad.
class CaducidadCard extends StatelessWidget {
  const CaducidadCard({super.key, required this.item});

  final StockVehiculoEntity item;

  @override
  Widget build(BuildContext context) {
    final DateTime fechaCaducidad = item.fechaCaducidad!;
    final int diasRestantes = fechaCaducidad.difference(DateTime.now()).inDays;
    final bool estaVencido = diasRestantes < 0;
    final Color color = _colorEstado(estaVencido, diasRestantes);
    final TextStyle estiloSecundario = AppTextStyles.caption.copyWith(fontWeight: FontWeight.w400);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: VehiculoCardStyles.tarjeta(borde: color),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: Center(child: Icon(_iconoEstado(estaVencido, diasRestantes), color: color, size: 24)),
            ),
            const SizedBox(width: AppSizes.spacingMedium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.productoNombre ?? 'Producto desconocido',
                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _textoEstado(estaVencido, diasRestantes),
                    style: AppTextStyles.bodySmall.copyWith(color: color, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text('Vence: ${VehiculoCardStyles.fechaCorta(fechaCaducidad)}', style: estiloSecundario),
                  if (item.lote != null) ...[
                    const SizedBox(height: 4),
                    Text('Lote: ${item.lote}', style: estiloSecundario),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _colorEstado(bool estaVencido, int diasRestantes) {
    if (estaVencido) return AppColors.error;
    if (diasRestantes <= 7) return AppColors.error;
    if (diasRestantes <= 30) return AppColors.warning;
    return AppColors.success;
  }

  IconData _iconoEstado(bool estaVencido, int diasRestantes) {
    if (estaVencido) return Icons.error;
    if (diasRestantes <= 30) return Icons.warning_amber;
    return Icons.check_circle;
  }

  String _textoEstado(bool estaVencido, int diasRestantes) {
    if (estaVencido) return 'VENCIDO';
    if (diasRestantes == 0) return 'Vence hoy';
    if (diasRestantes == 1) return 'Vence mañana';
    if (diasRestantes <= 30) return 'Vence en $diasRestantes días';
    return 'Vigente';
  }
}
