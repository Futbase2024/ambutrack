import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../servicios/presentation/widgets/lista/servicios_filtro.dart';
import '../../../servicios/presentation/widgets/tipo_traslado_ui.dart';

/// Resumen de los servicios pendientes: total, idas, vueltas y en curso,
/// con un punto por servicio (en orden) coloreado según ida o vuelta.
/// El primero, el servicio actual, va relleno.
class HomeServiciosResumen extends StatelessWidget {
  const HomeServiciosResumen({super.key, required this.traslados});

  final List<TrasladoEntity> traslados;

  @override
  Widget build(BuildContext context) {
    final int idas = traslados.where((TrasladoEntity t) => TipoTrasladoUi.de(t) == TipoTrasladoUi.ida).length;
    final int vueltas = traslados.where((TrasladoEntity t) => TipoTrasladoUi.de(t) == TipoTrasladoUi.vuelta).length;
    final int enCurso = traslados.where(ServiciosFiltro.enMarcha).length;
    final int n = traslados.length;
    final String detalle = <String>[
      if (idas > 0) '$idas ${idas == 1 ? 'ida' : 'idas'}',
      if (vueltas > 0) '$vueltas ${vueltas == 1 ? 'vuelta' : 'vueltas'}',
      if (enCurso > 0) '$enCurso en curso',
    ].join(' · ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'HOY · $n ${n == 1 ? 'SERVICIO' : 'SERVICIOS'}',
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurface, letterSpacing: 0.6),
              ),
              if (detalle.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(detalle, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (int i = 0; i < n; i++) _Punto(color: TipoTrasladoUi.colorDe(traslados[i]), relleno: i == 0),
            ],
          ),
        ),
      ],
    );
  }
}

/// Punto de 12 px: relleno (servicio actual) o solo borde
class _Punto extends StatelessWidget {
  const _Punto({required this.color, required this.relleno});

  final Color color;
  final bool relleno;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: relleno ? color : AppColors.surfaceCard,
        border: Border.all(color: color, width: 2),
      ),
    );
  }
}
