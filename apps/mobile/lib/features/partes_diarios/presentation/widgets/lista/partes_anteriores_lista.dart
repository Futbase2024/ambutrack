import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/parte_turno.dart';
import 'parte_formato.dart';

/// Sección "Partes anteriores": lista agrupada, cada fila abre el detalle del día
class PartesAnterioresLista extends StatelessWidget {
  const PartesAnterioresLista({super.key, required this.partes});

  final List<ParteTurno> partes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Partes anteriores', style: AppTextStyles.title.copyWith(height: 26 / 20, color: AppColors.onSurface)),
        const SizedBox(height: 12),
        if (partes.isEmpty)
          Text(
            'No hay partes en los últimos 30 días.',
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
          )
        else
          AppTarjeta(
            radio: 16,
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                for (int i = 0; i < partes.length; i++) ...<Widget>[
                  if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.outline),
                  _ParteFila(parte: partes[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Fila: fecha, km y servicios, y badge de estado
class _ParteFila extends StatelessWidget {
  const _ParteFila({required this.parte});

  final ParteTurno parte;

  @override
  Widget build(BuildContext context) {
    final int? km = parte.inicio.kmRecorridos;
    final String detalle = <String>[
      if (km != null) ParteFormato.km(km),
      ParteFormato.servicios(parte.serviciosRealizados),
    ].join(' · ');

    return InkWell(
      onTap: () => context.push('/partes-diarios/dia?fecha=${ParteFormato.fechaQuery(parte.fecha)}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    ParteFormato.diaLargo(parte.fecha),
                    style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detalle,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w400,
                      color: AppColors.onSurfaceMuted,
                      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AppBadgeEstado(estilo: ParteFormato.estado(parte)),
          ],
        ),
      ),
    );
  }
}
