import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../servicios/presentation/widgets/traslado_formato.dart';
import '../utils/jt_formato.dart';

/// Tarjeta de un traslado: hora, paciente, ruta, estado, vehículo y conductor
class JtTrasladoCard extends StatelessWidget {
  const JtTrasladoCard({
    super.key,
    required this.traslado,
    required this.vehiculo,
    required this.conductor,
    required this.onTap,
  });

  final TrasladoEntity traslado;
  final String vehiculo;
  final String conductor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final bool sinRecursos = t.idVehiculo == null || t.idPersonalConductor == null;
    return AppTarjeta(
      onTap: onTap,
      colorBorde: GrupoTraslado.de(t).color.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(TrasladoFormato.hora(t), style: AppTextStyles.title.copyWith(color: AppColors.primary)),
              const SizedBox(width: 8),
              Text(
                '${tipoTrasladoTexto(t)}${t.codigo == null ? '' : ' · ${t.codigo}'}',
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              ),
              const Spacer(),
              AppBadgeEstado(estilo: estiloEstadoTraslado(t)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            pacienteTraslado(t),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            '${lugarTraslado(t.origen, t.tipoOrigen)} → ${lugarTraslado(t.destino, t.tipoDestino)}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: 8),
          _Recursos(texto: '$vehiculo · $conductor', aviso: sinRecursos && GrupoTraslado.pendientes.contiene(t)),
        ],
      ),
    );
  }
}

class _Recursos extends StatelessWidget {
  const _Recursos({required this.texto, required this.aviso});

  final String texto;
  final bool aviso;

  @override
  Widget build(BuildContext context) {
    final Color color = aviso ? AppColors.warning : AppColors.onSurfaceMuted;
    return Row(
      children: <Widget>[
        Icon(aviso ? Icons.warning_amber_rounded : Icons.airport_shuttle_outlined, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(color: aviso ? AppColors.onSurface : color),
          ),
        ),
      ],
    );
  }
}
