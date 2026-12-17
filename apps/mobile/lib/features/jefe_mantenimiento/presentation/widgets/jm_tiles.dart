import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../utils/jm_formato.dart';
import '../utils/jm_resumen_flota.dart';

/// Fila Stitch de una incidencia: icono, vehículo y antigüedad, título y badge de prioridad (o estado)
class JmIncidenciaTile extends StatelessWidget {
  const JmIncidenciaTile({super.key, required this.item, required this.onTap, this.mostrarEstado = false});

  final JmIncidenciaConVehiculo item;
  final VoidCallback onTap;

  /// Badge de estado en lugar del de prioridad (ficha del vehículo, donde hay resueltas)
  final bool mostrarEstado;

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity i = item.incidencia;
    final String hace = antiguedad(i.fechaReporte);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            JefaturaIconoTintado(icono: iconoTipoIncidencia(i.tipo), color: colorPrioridad(i.prioridad)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          item.vehiculo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: JefaturaTexto.monoMd,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('${hace[0].toUpperCase()}${hace.substring(1)}', style: JefaturaTexto.labelSm),
                    ],
                  ),
                  Text(
                    i.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JefaturaTexto.labelMd.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppBadgeEstado(estilo: mostrarEstado ? estiloEstadoIncidencia(i.estado) : estiloPrioridad(i.prioridad)),
          ],
        ),
      ),
    );
  }
}

/// Fila Stitch de un vencimiento con barra de urgencia: "ITV · 4821-KLP ······ 6 días"
class JmVencimientoBarra extends StatelessWidget {
  const JmVencimientoBarra({super.key, required this.alerta, this.onTap});

  final AlertaMantenimientoEntity alerta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = colorUrgenciaPlazo(alerta.dias);
    final String? matricula = alerta.vehiculoMatricula?.toUpperCase();
    final double progreso = alerta.dias <= 0 ? 1 : (1 - alerta.dias / 30).clamp(0.08, 1);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: alerta.tipo.displayName,
                      children: <InlineSpan>[
                        if (matricula != null && matricula.isNotEmpty) ...<InlineSpan>[
                          const TextSpan(text: ' · '),
                          TextSpan(text: matricula, style: JefaturaTexto.monoMd),
                        ],
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JefaturaTexto.labelMd,
                  ),
                ),
                const SizedBox(width: 8),
                Text(textoPlazo(alerta.dias), style: JefaturaTexto.labelSm.copyWith(color: color)),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progreso,
                minHeight: 10,
                color: color,
                backgroundColor: AppColors.surfaceSubtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila de un vencimiento (lista completa de vencimientos y ficha del vehículo)
class JmVencimientoTile extends StatelessWidget {
  const JmVencimientoTile({super.key, required this.alerta, this.onTap});

  final AlertaMantenimientoEntity alerta;

  /// Abre el detalle (sin él, la fila no es pulsable y no lleva flecha)
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = colorVencimiento(alerta);
    final String? matricula = alerta.vehiculoMatricula?.toUpperCase();
    final VoidCallback? tap = onTap;
    return InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: <Widget>[
            JefaturaIconoTintado(icono: iconoAlerta(alerta.tipo), color: color, tamano: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    alerta.tipo.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                  ),
                  if (matricula != null && matricula.isNotEmpty) Text(matricula, style: JefaturaTexto.labelSm),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
              child: Text(
                alerta.diasTexto,
                style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ),
            if (tap != null) ...<Widget>[
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
            ],
          ],
        ),
      ),
    );
  }
}
