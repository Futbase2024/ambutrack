import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../utils/jm_resumen_flota.dart';
import 'jm_comunes.dart';
import 'jm_tiles.dart';

/// Indicadores de flota en rejilla 2×2
class JmIndicadores extends StatelessWidget {
  const JmIndicadores({super.key, required this.resumen});

  final JmResumenFlota resumen;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _Kpi(valor: resumen.operativos, etiqueta: 'Operativos', color: AppColors.success),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Kpi(valor: resumen.enTaller, etiqueta: 'En taller', color: AppColors.warning),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _Kpi(valor: resumen.deBaja, etiqueta: 'De baja', color: AppColors.error),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Kpi(
                valor: resumen.incidenciasAbiertas,
                etiqueta: 'Incidencias abiertas',
                color: AppColors.primary,
                onTap: () => context.go('/jefe-mantenimiento/incidencias'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.valor, required this.etiqueta, required this.color, this.onTap});

  final int valor;
  final String etiqueta;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('$valor', style: AppTextStyles.display.copyWith(color: color)),
          const SizedBox(height: 2),
          Text(etiqueta, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
        ],
      ),
    );
  }
}

/// Incidencias de prioridad alta o crítica sin resolver (las más antiguas primero)
class JmUrgentesSeccion extends StatelessWidget {
  const JmUrgentesSeccion({super.key, required this.urgentes});

  final List<JmIncidenciaConVehiculo> urgentes;

  @override
  Widget build(BuildContext context) {
    return JmSeccion(
      titulo: 'Urgente',
      icono: Icons.priority_high_rounded,
      color: AppColors.error,
      child: urgentes.isEmpty
          ? const JmVacio('No hay incidencias urgentes abiertas.')
          : Column(
              children: <Widget>[
                for (final JmIncidenciaConVehiculo u in urgentes)
                  JmIncidenciaTile(
                    item: u,
                    onTap: () => context.push<void>('/jefe-mantenimiento/incidencias/${u.incidencia.id}'),
                  ),
              ],
            ),
    );
  }
}

/// ITV, seguros, homologaciones y revisiones que vencen en ≤30 días (o vencidos)
class JmVencimientosSeccion extends StatelessWidget {
  const JmVencimientosSeccion({super.key, required this.vencimientos});

  final List<AlertaMantenimientoEntity> vencimientos;

  @override
  Widget build(BuildContext context) {
    return JmSeccion(
      titulo: 'Próximos vencimientos',
      icono: Icons.event_busy_rounded,
      color: AppColors.warning,
      child: vencimientos.isEmpty
          ? const JmVacio('Nada vence en los próximos 30 días.')
          : Column(
              children: <Widget>[for (final AlertaMantenimientoEntity a in vencimientos) JmVencimientoTile(alerta: a)],
            ),
    );
  }
}

/// Material del almacén con stock bajo o a punto de caducar
class JmMaterialSeccion extends StatelessWidget {
  const JmMaterialSeccion({super.key, required this.material});

  final List<JmLineaStock> material;

  @override
  Widget build(BuildContext context) {
    return JmSeccion(
      titulo: 'Material',
      icono: Icons.inventory_2_rounded,
      accion: TextButton(onPressed: () => context.go('/jefe-mantenimiento/almacen'), child: const Text('Ver almacén')),
      child: material.isEmpty
          ? const JmVacio('Sin avisos de stock ni caducidades.')
          : Column(children: <Widget>[for (final JmLineaStock l in material) JmMaterialTile(linea: l)]),
    );
  }
}
