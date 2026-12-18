import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/states/app_empty_state.dart';
import '../../../domain/ruta_compartida_conductor.dart';
import '../../../domain/ruta_mapa_puntos.dart';
import '../../cubit/ruta_mapa_cubit.dart';

/// Mapa de la ruta compartida: recorrido de lo que queda, paradas numeradas
/// (azul recoger, verde dejar, gris hecha) y la ambulancia si hay GPS
class RutaMapaVista extends StatelessWidget {
  const RutaMapaVista({super.key, required this.ruta, required this.mapa});

  final RutaCompartidaConductor ruta;
  final RutaMapaState mapa;

  /// Color de la parada: gris si ya está hecha
  static Color colorDe(ParadaRutaConductor p) {
    if (!RutaCompartidaConductor.pendiente(p)) return AppColors.gray400;
    return p.esRecogida ? AppColors.primary : AppColors.secondary;
  }

  List<LatLng> get _lineaRecta => <LatLng>[
        if (mapa.salida case final LatLng s) s,
        for (final ParadaRutaConductor p in ruta.paradas)
          if (RutaCompartidaConductor.pendiente(p))
            if (mapa.puntos[RutaMapaPuntos.clave(p)] case final LatLng ll) ll,
      ];

  @override
  Widget build(BuildContext context) {
    final List<LatLng> todos = <LatLng>[...mapa.puntos.values, if (mapa.salida case final LatLng s) s];
    if (todos.isEmpty) {
      return const AppEmptyState(
        icon: Icons.location_off_outlined,
        title: 'Paradas sin ubicar',
        message: 'Ninguna dirección de la ruta tiene su punto guardado en el mapa.',
      );
    }
    final List<LatLng> linea = mapa.trazado ?? _lineaRecta;
    return FlutterMap(
      key: ValueKey<int>(todos.length),
      options: MapOptions(
        initialCenter: todos.first,
        initialZoom: 13,
        initialCameraFit: todos.length > 1
            ? CameraFit.coordinates(coordinates: todos, padding: const EdgeInsets.all(40), maxZoom: 16)
            : null,
      ),
      children: <Widget>[
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.emertrack.app',
          maxZoom: 19,
        ),
        if (linea.length > 1)
          PolylineLayer(polylines: <Polyline>[Polyline(points: linea, color: AppColors.primary, strokeWidth: 4)]),
        MarkerLayer(
          markers: <Marker>[
            // Las hechas debajo para que no tapen las pendientes
            for (final ParadaRutaConductor p in <ParadaRutaConductor>[
              ...ruta.paradas.where((ParadaRutaConductor p) => !RutaCompartidaConductor.pendiente(p)),
              ...ruta.paradas.where(RutaCompartidaConductor.pendiente),
            ])
              if (mapa.puntos[RutaMapaPuntos.clave(p)] case final LatLng ll)
                Marker(point: ll, width: 34, height: 34, child: RutaMarcadorNumero(numero: p.orden, color: colorDe(p))),
            if (mapa.salida case final LatLng s)
              Marker(point: s, width: 36, height: 36, child: const _MarcadorAmbulancia()),
          ],
        ),
      ],
    );
  }
}

/// Círculo con el número de la parada (mismo estilo en mapa y lista)
class RutaMarcadorNumero extends StatelessWidget {
  const RutaMarcadorNumero({super.key, required this.numero, required this.color, this.tamano = 34});

  final int numero;
  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text('$numero', style: AppTextStyles.subtitle.copyWith(color: Colors.white, fontSize: 15)),
    );
  }
}

class _MarcadorAmbulancia extends StatelessWidget {
  const _MarcadorAmbulancia();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.onSurface,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: const Icon(Icons.airport_shuttle_rounded, size: 18, color: Colors.white),
    );
  }
}
