import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_vehiculo/reproduccion_recorrido.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Modo (planificado / GPS real), play/pausa, reloj simulado, barra de tiempo y velocidad
class ControlesReproduccion extends StatelessWidget {
  const ControlesReproduccion({required this.repro, required this.color, super.key});

  final ReproduccionRecorrido repro;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bool vacia = repro.linea.vacia;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SelectorModo(repro: repro),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            IconButton.filled(
              tooltip: repro.reproduciendo ? 'Pausar' : 'Reproducir',
              onPressed: vacia ? null : repro.alternar,
              style: IconButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
              icon: Icon(repro.reproduciendo ? Icons.pause : Icons.play_arrow),
            ),
            const SizedBox(width: 6),
            Text(
              repro.actual == null ? '--:--' : DateFormat('HH:mm').format(repro.actual!),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.gray900,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            Expanded(
              child: Slider(
                value: repro.progreso,
                activeColor: color,
                onChanged: vacia ? null : repro.irA,
              ),
            ),
          ],
        ),
        Row(
          children: <Widget>[
            const Text('Velocidad', style: TextStyle(fontSize: 12, color: AppColors.gray600)),
            const SizedBox(width: 8),
            for (final int v in ReproduccionRecorrido.velocidades)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text('$v min/s'),
                  labelStyle: const TextStyle(fontSize: 11.5),
                  visualDensity: VisualDensity.compact,
                  selected: repro.velocidad == v,
                  selectedColor: color.withValues(alpha: 0.15),
                  onSelected: (_) => repro.cambiarVelocidad(v),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SelectorModo extends StatelessWidget {
  const _SelectorModo({required this.repro});

  final ReproduccionRecorrido repro;

  String get _textoGps {
    if (repro.cargandoGps) {
      return 'GPS real (cargando…)';
    }
    return repro.hayGps ? 'GPS real (${repro.gps.length} pos.)' : 'GPS real (sin datos)';
  }

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<ModoReproduccion>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: <ButtonSegment<ModoReproduccion>>[
        const ButtonSegment<ModoReproduccion>(
          value: ModoReproduccion.planificado,
          icon: Icon(Icons.route_outlined, size: 16),
          label: Text('Planificado', style: TextStyle(fontSize: 12.5)),
        ),
        ButtonSegment<ModoReproduccion>(
          value: ModoReproduccion.gps,
          enabled: repro.hayGps,
          icon: const Icon(Icons.gps_fixed, size: 16),
          label: Text(_textoGps, style: const TextStyle(fontSize: 12.5)),
        ),
      ],
      selected: <ModoReproduccion>{repro.modo},
      onSelectionChanged: (Set<ModoReproduccion> s) => repro.cambiarModo(s.first),
    );
  }
}
