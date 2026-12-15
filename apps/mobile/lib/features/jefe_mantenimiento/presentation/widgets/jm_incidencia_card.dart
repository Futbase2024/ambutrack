import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../utils/jm_formato.dart';
import '../utils/jm_resumen_flota.dart';

/// Tarjeta de incidencia de la lista: vehículo, quién y cuándo, prioridad/estado y descripción
class JmIncidenciaCard extends StatelessWidget {
  const JmIncidenciaCard({super.key, required this.item, required this.onTap});

  final JmIncidenciaConVehiculo item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity i = item.incidencia;
    final bool abierta = incidenciaAbierta(i) && i.estado != EstadoIncidencia.enReparacion;
    final String texto = (i.descripcion.trim().isNotEmpty ? i.descripcion : i.titulo).trim();
    return AppTarjeta(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(item.vehiculo, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
                    const SizedBox(height: 2),
                    Text(
                      '${i.reportadoPorNombre.toUpperCase()} · ${fechaCorta(i.fechaReporte)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IntrinsicWidth(
                child: AppBadgeEstado(
                  estilo: abierta ? estiloPrioridad(i.prioridad) : estiloEstadoIncidencia(i.estado),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            texto,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, height: 1.4),
          ),
          if (abierta) ...<Widget>[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Ver detalle',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
