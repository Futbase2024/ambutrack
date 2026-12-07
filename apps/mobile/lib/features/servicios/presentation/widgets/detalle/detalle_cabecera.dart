import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../estado_traslado_ui.dart';
import '../traslado_formato.dart';

/// Cabecera del detalle: estado, motivo, ida/vuelta, código, hora de la cita y progreso
class DetalleCabecera extends StatelessWidget {
  const DetalleCabecera({super.key, required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = EstadoTraslado.fromValue(traslado.estado);
    final String? relativa = TrasladoFormato.relativa(traslado);
    final String? motivo = traslado.motivoTraslado?.nombre;
    return Container(
      width: double.infinity,
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(20, AppSizes.paddingMedium, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSizes.spacingSmall,
            runSpacing: AppSizes.spacingSmall,
            children: <Widget>[
              _Chip(icon: estado?.icono ?? Icons.help_outline, texto: estado?.label ?? 'N/A'),
              if ((motivo ?? '').isNotEmpty) _Chip(icon: Icons.local_hospital, texto: motivo!.toUpperCase()),
              if (traslado.tipoTraslado != null)
                _Chip(
                  icon: traslado.tipoTraslado == 'vuelta' ? Icons.u_turn_left : Icons.arrow_forward,
                  texto: traslado.tipoTrasladoFormateado.toUpperCase(),
                ),
              if ((traslado.codigo ?? '').isNotEmpty) _Chip(texto: traslado.codigo!, alpha: 0.15),
            ],
          ),
          const SizedBox(height: AppSizes.spacingMedium),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(TrasladoFormato.hora(traslado), style: AppTextStyles.display.copyWith(color: Colors.white)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  relativa != null ? 'Cita $relativa' : TrasladoFormato.fecha(traslado),
                  style: AppTextStyles.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ),
            ],
          ),
          if (estado != null && estado.estaEnCurso) ...<Widget>[
            const SizedBox(height: AppSizes.spacingMedium),
            _ProgresoPasos(actual: estado.indicePaso),
          ],
          if (traslado.ultimaActualizacionEstado != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              'Última actualización: ${TrasladoFormato.fechaHora(traslado.ultimaActualizacionEstado!)}',
              style: AppTextStyles.caption.copyWith(color: Colors.white.withValues(alpha: 0.8)),
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.texto, this.icon, this.alpha = 0.2});

  final String texto;
  final IconData? icon;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: AppSizes.paddingSmall),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: AppSizes.spacingSmall),
          ],
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra de 5 pasos: Recibido · Origen · Salida · Destino · Fin
class _ProgresoPasos extends StatelessWidget {
  const _ProgresoPasos({required this.actual});

  final int actual;

  static const List<String> _nombres = <String>['Recibido', 'Origen', 'Salida', 'Destino', 'Fin'];

  @override
  Widget build(BuildContext context) {
    final int total = EstadoTrasladoUi.pasos.length;
    return Semantics(
      label: 'Paso ${actual + 1} de $total',
      child: Row(
        children: List<Widget>.generate(total, (int i) {
          final bool hecho = i <= actual;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == total - 1 ? 0 : 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: hecho ? 1 : 0.25),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: AppSizes.spacingXSmall),
                  Text(
                    _nombres[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.overline.copyWith(color: Colors.white.withValues(alpha: hecho ? 1 : 0.6)),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
