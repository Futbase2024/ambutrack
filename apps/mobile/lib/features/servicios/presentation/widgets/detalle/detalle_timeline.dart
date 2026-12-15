import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../estado_traslado_ui.dart';
import 'detalle_seccion.dart';

/// Progreso del traslado en 5 pasos (los de [EstadoTrasladoUi.pasos]):
/// Recibido · En origen · A bordo · En destino · Fin
///
/// Debajo de cada paso hecho va la hora en que se marcó (cronas del traslado).
/// Solo se pinta si el traslado está en curso o finalizado.
class DetalleTimeline extends StatelessWidget {
  const DetalleTimeline({super.key, required this.traslado});

  final TrasladoEntity traslado;

  static const List<String> _nombres = <String>['Recibido', 'En origen', 'A bordo', 'En destino', 'Fin'];

  static final DateFormat _hora = DateFormat('HH:mm');

  /// Hora de cada paso, en el mismo orden que [_nombres]
  static List<DateTime?> horasPasos(TrasladoEntity t) => <DateTime?>[
        t.fechaRecibidoConductor,
        t.fechaEnOrigen,
        t.fechaSaliendoOrigen ?? t.fechaEnTransito,
        t.fechaEnDestino,
        t.fechaFinalizado,
      ];

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? e = EstadoTraslado.fromValue(traslado.estado);
    if (e == null || !(e.estaEnCurso || e == EstadoTraslado.finalizado)) return const SizedBox.shrink();
    final int actual = e.indicePaso;
    final List<DateTime?> horas = horasPasos(traslado);
    return Semantics(
      label: 'Paso ${actual + 1} de ${_nombres.length}: ${actual >= 0 ? _nombres[actual] : 'sin iniciar'}',
      excludeSemantics: true,
      child: DetalleTarjeta(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int i = 0; i < _nombres.length; i++)
              Expanded(
                child: _Paso(
                  numero: i + 1,
                  nombre: _nombres[i],
                  hecho: i <= actual,
                  hora: i <= actual && horas[i] != null ? _hora.format(horas[i]!) : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({required this.numero, required this.nombre, required this.hecho, this.hora});

  final int numero;
  final String nombre;
  final bool hecho;

  /// "HH:mm" o null si el paso no tiene hora registrada
  final String? hora;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hecho ? AppColors.primary : AppColors.surfaceSubtle,
            shape: BoxShape.circle,
            border: hecho ? null : Border.all(color: AppColors.outline),
          ),
          child: hecho
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : Text('$numero', style: AppTextStyles.overline.copyWith(color: AppColors.onSurfaceMuted)),
        ),
        const SizedBox(height: 4),
        Text(
          nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(color: hecho ? AppColors.primary : AppColors.onSurfaceMuted),
        ),
        const SizedBox(height: 2),
        // Siempre ocupa su línea para que todos los pasos queden alineados
        Text(
          hora ?? ' ',
          maxLines: 1,
          textAlign: TextAlign.center,
          style: AppTextStyles.overline.copyWith(
            color: AppColors.onSurfaceMuted,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
