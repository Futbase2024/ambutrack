import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Línea de la tarjeta con la ruta compartida y las horas:
/// "Ruta compartida · parada 1 · Recogida estimada 10:50 · Cita 11:30".
/// No pinta nada si el traslado no va en ruta ni tiene cita.
class ServicioRutaInfo extends StatelessWidget {
  const ServicioRutaInfo({super.key, required this.traslado});

  final TrasladoEntity traslado;

  static final DateFormat _hhmm = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final DateTime? estimada = t.rutaHoraEstimada;
    final DateTime? cita = t.horaCita;
    if (!t.enRutaCompartida && cita == null) return const SizedBox.shrink();
    final String texto = <String>[
      if (t.enRutaCompartida) 'Ruta compartida · parada ${t.rutaOrdenRecogida}',
      if (estimada != null) 'Recogida estimada ${_hhmm.format(estimada)}',
      if (cita != null) 'Cita ${_hhmm.format(cita)}',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: <Widget>[
          Icon(
            t.enRutaCompartida ? Icons.alt_route : Icons.event_outlined,
            size: 16,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              texto,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
