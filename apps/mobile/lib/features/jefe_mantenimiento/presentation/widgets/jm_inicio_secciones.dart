import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../utils/jm_resumen_flota.dart';
import 'jm_tiles.dart';

/// Indicadores de flota en una fila: operativos, en taller, de baja e incidencias abiertas
class JmIndicadores extends StatelessWidget {
  const JmIndicadores({super.key, required this.resumen});

  final JmResumenFlota resumen;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: JefaturaKpi(valor: resumen.operativos, etiqueta: 'Operativos', color: AppColors.success),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: JefaturaKpi(valor: resumen.enTaller, etiqueta: 'En taller', color: AppColors.warning),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: JefaturaKpi(valor: resumen.deBaja, etiqueta: 'De baja', color: AppColors.error),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: JefaturaKpi(
            valor: resumen.incidenciasAbiertas,
            etiqueta: 'Incidencias',
            color: AppColors.primary,
            onTap: () => context.go('/jefe-mantenimiento/incidencias'),
          ),
        ),
      ],
    );
  }
}

/// Incidencias de prioridad alta o crítica sin resolver (las más antiguas primero)
class JmUrgentesSeccion extends StatelessWidget {
  const JmUrgentesSeccion({super.key, required this.urgentes});

  final List<JmIncidenciaConVehiculo> urgentes;

  @override
  Widget build(BuildContext context) {
    return JefaturaSeccion(
      titulo: 'Urgente',
      icono: Icons.priority_high_rounded,
      color: AppColors.error,
      child: urgentes.isEmpty
          ? const JefaturaVacio('No hay incidencias urgentes abiertas.')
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
    return JefaturaSeccion(
      titulo: 'Próximos vencimientos',
      icono: Icons.event_busy_rounded,
      color: AppColors.warning,
      child: vencimientos.isEmpty
          ? const JefaturaVacio('Nada vence en los próximos 30 días.')
          : Column(
              children: <Widget>[for (final AlertaMantenimientoEntity a in vencimientos) JmVencimientoTile(alerta: a)],
            ),
    );
  }
}
