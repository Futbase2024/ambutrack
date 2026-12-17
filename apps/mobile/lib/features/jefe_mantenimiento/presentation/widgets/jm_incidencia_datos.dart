import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Tarjeta Stitch con el vehículo, cuándo y quién la reportó, y la descripción de la avería
class JmIncidenciaDatos extends StatelessWidget {
  const JmIncidenciaDatos({super.key, required this.incidencia, required this.vehiculo});

  final IncidenciaVehiculoEntity incidencia;

  /// "Indicativo · matrícula" (null si no se ha encontrado el vehículo)
  final String? vehiculo;

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity i = incidencia;
    final String titulo = i.titulo.trim();
    final String descripcion = i.descripcion.trim();
    final double? km = i.kilometrajeReporte;
    final String extra = <String>[
      i.tipo.name[0].toUpperCase() + i.tipo.name.substring(1),
      if (km != null) '${NumberFormat.decimalPattern('es').format(km.round())} km',
      if (i.ubicacionReporte?.trim().isNotEmpty ?? false) i.ubicacionReporte!.trim(),
    ].join(' · ');
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  vehiculo ?? 'Vehículo',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: JefaturaTexto.monoMd.copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 8),
              Text(fechaCorta(i.fechaReporte), style: JefaturaTexto.labelSm),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Reportada por ${i.reportadoPorNombre.toUpperCase()}',
            style: JefaturaTexto.labelMd.copyWith(color: AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: 8),
          if (titulo.isNotEmpty && titulo != descripcion) ...<Widget>[
            Text(titulo, style: JefaturaTexto.labelLg),
            const SizedBox(height: 4),
          ],
          if (descripcion.isNotEmpty)
            Text(descripcion, style: JefaturaTexto.labelMd.copyWith(fontSize: 15, height: 1.45)),
          const SizedBox(height: 8),
          Text(extra, style: JefaturaTexto.labelSm),
        ],
      ),
    );
  }
}
