import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../utils/taller_formato.dart';

/// Línea de tiempo de la orden: a qué estado pasó, cuándo y quién (más reciente arriba)
class TallerHistorialOrden extends StatelessWidget {
  const TallerHistorialOrden({super.key, required this.historial});

  final List<CambioEstadoOrdenEntity> historial;

  @override
  Widget build(BuildContext context) {
    if (historial.isEmpty) {
      return const Text('Sin cambios registrados.', style: JefaturaTexto.labelSm);
    }
    final List<CambioEstadoOrdenEntity> pasos = historial.reversed.toList();
    return Column(
      children: <Widget>[
        for (int i = 0; i < pasos.length; i++) _Paso(cambio: pasos[i], ultimo: i == pasos.length - 1, actual: i == 0),
      ],
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({required this.cambio, required this.ultimo, required this.actual});

  final CambioEstadoOrdenEntity cambio;
  final bool ultimo;
  final bool actual;

  @override
  Widget build(BuildContext context) {
    final Color color = actual ? AppColors.primary : AppColors.onSurfaceMuted;
    final String? quien = cambio.usuarioNombre;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Column(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(iconoEstadoOrden(cambio.estado), size: 16, color: color),
              ),
              if (!ultimo) Expanded(child: Container(width: 2, color: AppColors.outline)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: ultimo ? 0 : 16, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    cambio.estado.displayName,
                    style: JefaturaTexto.labelLg.copyWith(color: actual ? AppColors.primary : AppColors.onSurface),
                  ),
                  Text(
                    quien == null ? fechaCorta(cambio.fecha) : '${fechaCorta(cambio.fecha)} · $quien',
                    style: JefaturaTexto.labelSm,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
