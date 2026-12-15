import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../badges/app_badge_estado.dart';
import 'jefatura_formato.dart';

/// Fila de un vehículo de la flota: etiqueta, tipo, km, estado operativo y avisos del modo
class JefaturaVehiculoTile extends StatelessWidget {
  const JefaturaVehiculoTile({
    super.key,
    required this.vehiculo,
    required this.onTap,
    this.avisos = const <AppBadgeEstilo>[],
  });

  final VehiculoEntity vehiculo;
  final VoidCallback onTap;

  /// Badges adicionales (incidencias abiertas, ITS...)
  final List<AppBadgeEstilo> avisos;

  @override
  Widget build(BuildContext context) {
    final double? km = vehiculo.kmActual;
    final String detalle = <String>[
      if (vehiculo.tipoVehiculo.isNotEmpty) vehiculo.tipoVehiculo,
      if (km != null) '${NumberFormat.decimalPattern('es').format(km.round())} km',
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(etiquetaVehiculo(vehiculo), style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
                  if (detalle.isNotEmpty)
                    Text(detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      AppBadgeEstado(estilo: estiloEstadoVehiculo(vehiculo.estado)),
                      for (final AppBadgeEstilo a in avisos) AppBadgeEstado(estilo: a),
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
