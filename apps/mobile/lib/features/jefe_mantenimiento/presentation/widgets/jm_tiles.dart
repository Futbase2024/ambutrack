import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../utils/jm_formato.dart';
import '../utils/jm_resumen_flota.dart';

/// Fila de una incidencia: vehículo, título, quién y cuándo, prioridad
class JmIncidenciaTile extends StatelessWidget {
  const JmIncidenciaTile({super.key, required this.item, required this.onTap, this.mostrarEstado = false});

  final JmIncidenciaConVehiculo item;
  final VoidCallback onTap;
  final bool mostrarEstado;

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity i = item.incidencia;
    final int fotos = i.fotosUrls?.length ?? 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(item.vehiculo, style: AppTextStyles.caption.copyWith(color: AppColors.primary)),
                  const SizedBox(height: 2),
                  Text(i.titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.body),
                  const SizedBox(height: 2),
                  Text(
                    '${i.reportadoPorNombre.toUpperCase()} · ${antiguedad(i.fechaReporte)}'
                    '${fotos > 0 ? ' · $fotos foto${fotos == 1 ? '' : 's'}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      AppBadgeEstado(estilo: estiloPrioridad(i.prioridad)),
                      if (mostrarEstado) AppBadgeEstado(estilo: estiloEstadoIncidencia(i.estado)),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
          ],
        ),
      ),
    );
  }
}

/// Fila de un vencimiento (alerta de mantenimiento con plazo)
class JmVencimientoTile extends StatelessWidget {
  const JmVencimientoTile({super.key, required this.alerta});

  final AlertaMantenimientoEntity alerta;

  @override
  Widget build(BuildContext context) {
    final Color color = alerta.dias < 0
        ? AppColors.error
        : alerta.dias <= 7
        ? AppColors.warning
        : AppColors.info;
    final double progreso = alerta.dias < 0 ? 1 : (1 - alerta.dias / 30).clamp(0.05, 1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${alerta.tipo.displayName} · ${alerta.vehiculoMatricula?.toUpperCase() ?? '—'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                alerta.diasTexto,
                style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progreso,
              minHeight: 6,
              color: color,
              backgroundColor: AppColors.surfaceSubtle,
            ),
          ),
        ],
      ),
    );
  }
}
