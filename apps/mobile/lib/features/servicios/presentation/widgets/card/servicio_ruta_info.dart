import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Franja de la tarjeta con la ruta compartida y las horas, justo bajo la hora:
/// "Parada 1 · Recogida estimada 10:15 · Cita 11:00".
/// Sin ruta solo muestra la cita (si hay). No pinta nada si no hay ninguna.
class ServicioRutaInfo extends StatelessWidget {
  const ServicioRutaInfo({super.key, required this.traslado});

  final TrasladoEntity traslado;

  static final DateFormat _hhmm = DateFormat('HH:mm');

  /// Hora que manda para el conductor: la recogida estimada si va en ruta
  /// compartida; si no, la programada. `null` si no hay ninguna.
  static DateTime? horaOperativa(TrasladoEntity t) {
    final DateTime? estimada = t.rutaHoraEstimada;
    if (t.enRutaCompartida && estimada != null) return estimada;
    return t.horaProgramada;
  }

  /// "10:15" (o "--:--") con [horaOperativa]
  static String textoHora(TrasladoEntity t) {
    final DateTime? h = horaOperativa(t);
    return h == null ? '--:--' : _hhmm.format(h);
  }

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final DateTime? estimada = t.rutaHoraEstimada;
    final DateTime? cita = t.horaCita;
    if (!t.enRutaCompartida && cita == null) return const SizedBox.shrink();
    final TextStyle estilo = AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.primary);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: <Widget>[
          Icon(t.enRutaCompartida ? Icons.alt_route : Icons.event_outlined, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  if (t.enRutaCompartida)
                    TextSpan(
                      text: 'Parada ${t.rutaOrdenRecogida}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  if (t.enRutaCompartida && estimada != null)
                    TextSpan(text: ' · Recogida estimada ${_hhmm.format(estimada)}'),
                  if (cita != null) TextSpan(text: '${t.enRutaCompartida ? ' · ' : ''}Cita ${_hhmm.format(cita)}'),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: estilo.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
