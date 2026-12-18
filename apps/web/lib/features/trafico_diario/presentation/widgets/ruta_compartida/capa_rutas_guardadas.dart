import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/sugeridor_rutas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Colores de las rutas guardadas, uno por conductor (se repiten si hay muchos)
const List<Color> coloresRutaMapa = <Color>[
  AppColors.primary,
  AppColors.success,
  AppColors.warning,
  AppColors.info,
  AppColors.secondary,
  AppColors.emergency,
];

/// Paradas de una ruta guardada (un conductor) en su orden
class RutaGuardadaMapa {
  const RutaGuardadaMapa({required this.conductor, required this.puntos, required this.color});

  final String conductor;
  final List<LatLng> puntos;
  final Color color;

  /// Agrupa por conductor los traslados con orden de ruta y ordena sus paradas
  static List<RutaGuardadaMapa> desde(List<TrasladoEntity> traslados, PuntoTraslado punto) {
    final Map<String, List<(int, LatLng)>> porConductor = <String, List<(int, LatLng)>>{};
    for (final TrasladoEntity t in traslados) {
      final String? c = t.idConductor;
      final int? r = t.rutaOrdenRecogida;
      final int? e = t.rutaOrdenEntrega;
      final LatLng? o = punto(t, origen: true);
      final LatLng? d = punto(t, origen: false);
      if (c == null || r == null || e == null || o == null || d == null) {
        continue;
      }
      porConductor.putIfAbsent(c, () => <(int, LatLng)>[]).addAll(<(int, LatLng)>[(r, o), (e, d)]);
    }
    final List<String> conductores = porConductor.keys.toList()..sort();
    return <RutaGuardadaMapa>[
      for (int i = 0; i < conductores.length; i++)
        RutaGuardadaMapa(
          conductor: conductores[i],
          color: coloresRutaMapa[i % coloresRutaMapa.length],
          puntos: (porConductor[conductores[i]]!..sort(((int, LatLng) a, (int, LatLng) b) => a.$1.compareTo(b.$1)))
              .map(((int, LatLng) p) => p.$2)
              .toList(),
        ),
    ];
  }
}

/// Capa del mapa con las rutas compartidas ya guardadas: línea por conductor y paradas numeradas
class CapaRutasGuardadas extends StatelessWidget {
  const CapaRutasGuardadas({required this.rutas, super.key});

  final List<RutaGuardadaMapa> rutas;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        PolylineLayer<Object>(
          polylines: <Polyline<Object>>[
            for (final RutaGuardadaMapa r in rutas)
              Polyline<Object>(points: r.puntos, color: r.color.withValues(alpha: 0.8), strokeWidth: 4),
          ],
        ),
        MarkerLayer(
          markers: <Marker>[
            for (final RutaGuardadaMapa r in rutas)
              for (int i = 0; i < r.puntos.length; i++)
                Marker(
                  point: r.puntos[i],
                  width: 18,
                  height: 18,
                  alignment: Alignment.bottomRight,
                  child: _NumeroParada(numero: i + 1, color: r.color),
                ),
          ],
        ),
      ],
    );
  }
}

class _NumeroParada extends StatelessWidget {
  const _NumeroParada({required this.numero, required this.color});

  final int numero;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Text('$numero', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white)),
    );
  }
}
