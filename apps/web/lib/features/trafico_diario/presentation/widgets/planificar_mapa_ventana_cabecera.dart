import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Cabecera de la ventana del mapa: día que se ve y si sigue a la planificación
class MapaVentanaCabecera extends StatelessWidget {
  const MapaVentanaCabecera({required this.dia, required this.sincronizado, required this.total, super.key});

  final DateTime dia;

  /// La ventana principal ya ha enviado su día y sus filtros
  final bool sincronizado;
  final int total;

  @override
  Widget build(BuildContext context) {
    final Color color = sincronizado ? AppColors.success : AppColors.warning;
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.map_outlined, size: 20, color: AppColors.primary),
          const SizedBox(width: 8),
          const Text(
            'Mapa · Planificar Servicios',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.gray900),
          ),
          const SizedBox(width: 16),
          Text(
            DateFormat('dd/MM/yyyy').format(dia),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.gray700),
          ),
          const SizedBox(width: 12),
          Text('$total traslados', style: const TextStyle(fontSize: 13, color: AppColors.gray500)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(sincronizado ? Icons.sync : Icons.sync_disabled, size: 14, color: color),
                const SizedBox(width: 4),
                Text(
                  sincronizado
                      ? 'Sincronizado con la ventana principal'
                      : 'Sin ventana principal: se ve todo el día',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
