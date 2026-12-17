import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../utils/rf_estado_vehiculo.dart';

/// Tarjeta de vehículo en la flota de farmacia: indicativo, matrícula, estado, oxígeno e ITS
class RfFlotaCard extends StatelessWidget {
  const RfFlotaCard({super.key, required this.estado, required this.onTap});

  final RfEstadoVehiculo estado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String descripcion = estado.descripcion;
    return AppTarjeta(
      onTap: onTap,
      colorBorde: switch (estado.gravedad) {
        RfGravedad.falta => AppColors.error.withValues(alpha: 0.4),
        RfGravedad.aviso => AppColors.warning.withValues(alpha: 0.4),
        RfGravedad.ok => null,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(estado.indicativo, style: JefaturaTexto.labelLg),
                        if (estado.tieneIndicativo)
                          Text(
                            estado.vehiculo.matricula.toUpperCase(),
                            style: JefaturaTexto.monoMd.copyWith(color: AppColors.onSurfaceMuted),
                          ),
                      ],
                    ),
                    if (descripcion.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(descripcion, style: JefaturaTexto.labelSm.copyWith(color: AppColors.onSurfaceMuted)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppBadgeEstado(estilo: estado.badge),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: <Widget>[
                Expanded(child: _Dato(titulo: 'Oxígeno', valor: estado.textoOxigeno)),
                const SizedBox(width: 8),
                Expanded(child: _Dato(titulo: 'ITS', valor: estado.textoIts)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.titulo, required this.valor});

  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(titulo, style: JefaturaTexto.labelSm),
        Text(
          valor,
          style: JefaturaTexto.labelMd.copyWith(fontFeatures: const <FontFeature>[FontFeature.tabularFigures()]),
        ),
      ],
    );
  }
}
