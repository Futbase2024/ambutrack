import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Tarjeta Stitch de un vehículo: "AMB-01 1234-ABC", "SVA · 118.420 km" y badge de estado
class JmVehiculoCard extends StatelessWidget {
  const JmVehiculoCard({super.key, required this.vehiculo, required this.incidenciasAbiertas, required this.onTap});

  final VehiculoEntity vehiculo;
  final int incidenciasAbiertas;
  final VoidCallback onTap;

  /// Borde de color según el estado (ámbar en taller, rojo de baja)
  static Color? _borde(VehiculoEstado estado) => switch (estado) {
    VehiculoEstado.activo => null,
    VehiculoEstado.mantenimiento || VehiculoEstado.reparacion => AppColors.warning.withValues(alpha: 0.4),
    VehiculoEstado.baja => AppColors.error.withValues(alpha: 0.4),
  };

  @override
  Widget build(BuildContext context) {
    final String? alias = (vehiculo.alias?.trim().isNotEmpty ?? false) ? vehiculo.alias : vehiculo.numeroInterno;
    final String indicativo = alias?.trim() ?? '';
    final String matricula = vehiculo.matricula.toUpperCase();
    final double? km = vehiculo.kmActual;
    final String detalle = <String>[
      if (vehiculo.tipoVehiculo.isNotEmpty) vehiculo.tipoVehiculo,
      if (km != null) '${NumberFormat.decimalPattern('es').format(km.round())} km',
      if (incidenciasAbiertas > 0) '$incidenciasAbiertas incidencia${incidenciasAbiertas == 1 ? '' : 's'}',
    ].join(' · ');
    return AppTarjeta(
      onTap: onTap,
      colorBorde: _borde(vehiculo.estado),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    if (indicativo.isNotEmpty) ...<Widget>[
                      Flexible(
                        child: Text(
                          indicativo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: JefaturaTexto.labelLg,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      matricula,
                      style: indicativo.isEmpty
                          ? JefaturaTexto.labelLg
                          : JefaturaTexto.monoMd.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  ],
                ),
                if (detalle.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    detalle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JefaturaTexto.labelMd.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppBadgeEstado(estilo: estiloEstadoVehiculo(vehiculo.estado)),
        ],
      ),
    );
  }
}
