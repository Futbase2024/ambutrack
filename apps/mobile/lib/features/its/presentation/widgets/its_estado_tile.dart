import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../utils/its_formato.dart';

/// Fila de un vehículo en la lista de ITS: matrícula, última inspección, vencimiento y estado
class ItsEstadoTile extends StatelessWidget {
  const ItsEstadoTile({super.key, required this.estado, required this.onTap, this.compacta = false});

  final ItsEstadoVehiculoEntity estado;
  final VoidCallback onTap;

  /// Sin padding horizontal (dentro de una tarjeta)
  final bool compacta;

  String get _detalle {
    final ItsEstadoVehiculoEntity e = estado;
    if (e.estado == ItsEstado.sinIts) {
      return 'Sin inspecciones registradas';
    }
    final DateTime? vence = e.fechaVencimiento;
    return <String>[
      if (e.fechaInspeccion != null) 'Inspección ${formatoFechaIts.format(e.fechaInspeccion!)}',
      if (vence != null) 'Vence ${formatoFechaIts.format(vence)}',
      if (e.deficienciasPendientes > 0)
        '${e.deficienciasPendientes} deficiencia${e.deficienciasPendientes == 1 ? '' : 's'}',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compacta ? 0 : 16, vertical: 10),
        child: Row(
          children: <Widget>[
            Icon(Icons.verified_outlined, color: colorEstadoIts(estado.estado), size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    etiquetaEstadoIts(estado),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(color: AppColors.onSurface),
                  ),
                  Text(_detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IntrinsicWidth(
                      child: AppBadgeEstado(estilo: estiloEstadoIts(estado.estado, dias: estado.diasRestantes)),
                    ),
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
